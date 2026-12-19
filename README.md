# termrl- a repository for understanding training on terminal tasks, short and long-horizon

Train a small open model to use a Linux terminal, on **one RunPod GPU pod**.

termrl follows the same idea as [tmax](https://github.com/hamishivi/tmax), simplified so it fits what a RunPod pod can do. It is often difficult to reproduce work on machine learning, 
and https://github.com/hamishivi/tmax is not an exception. The GitHub repository https://github.com/OpenEuroLLM/tmax-reproduction is an attempt at reproducing tmax, but they largely did not succeed
as far as getting the code to fully work and results to match. This repository is inspired by tmax, and works the same way, but instead of being specific to Allen Institute for AI architecture, it depends
on RunPod GPUs. RunPod is a rentable GPU resource which I use since I do not have a powerful GPU of my own. This was done with help from Claude.

| | tmax | termrl |
|---|---|---|
| Task sandbox | Docker / Podman / Apptainer containers, or Daytona | **No containers.** Each episode runs as its own unprivileged Linux user in a private directory |
| Task data | LLM-generated tasks with verifiers (TMax-15K) | LLM-generated tasks with verifiers (`generate_tasks.py`), plus a test set of 100 tasks and 10 long-horizon tasks |
| Training | SFT, then DPPO RL on multi-node clusters (Beaker) | Optional SFT warm start, then **DPPO** on 1 GPU |
| Serving / eval | vLLM + Harbor | vLLM + a built-in agent loop, reporting pass@k |

Why no containers: a RunPod pod *is* a Docker container, and you can't start Docker, Podman or Apptainer containers inside it. termrl isolates episodes with Linux users instead (details under [How the sandbox works](#how-the-sandbox-works)).

---

## 1. Create the pod

* **GPU:** 1× L40S / A6000 (48 GB) is plenty for 0.5B–3B models. Use 1× A100 / H100 (80 GB) for 7B models.
* **Template:** any recent RunPod PyTorch template (Ubuntu). termrl builds its own Python env with `uv`, so the template's torch version doesn't matter.
* **Storage:** attach a **network volume** (100 GB or more) mounted at `/workspace`. Models, caches and runs live there and survive pod restarts. Anything outside `/workspace` is wiped when the pod stops.
* **vCPUs:** episodes run on the CPU. Set `concurrency` (default 16) to about the number of vCPUs.
* **Environment variables / Secrets:** `TEACHER_BASE_URL`, `TEACHER_MODEL`, `TEACHER_API_KEY` (any OpenAI-compatible API, used to generate tasks), plus `HF_TOKEN` if you use gated models. See `.env.example`.

## 2. Install

From the pod's web terminal or SSH (as root, the default):

```bash
cd /workspace
git clone <your fork of this repo> termrl     # or upload the zip and unzip it here
cd termrl
bash scripts/runpod_setup.sh
source /etc/profile.d/termrl.sh
```

The setup script:
* installs the tools agents use in tasks (git, jq, sqlite3, make, ...);
* installs `uv` and the Python env;
* installs vLLM once into its own environment, `/workspace/.vllm/0.19.1` (about 10 GB; this takes a few minutes the first time);
* creates 32 sandbox users (each corresponding to an espisode);
* locks `/workspace`, the repo and `/root` so sandbox users can't read your secrets or the task solutions;
* runs a self-test and validates the tasks from the test set.

Re-run it after a pod restart: users and apt packages live outside `/workspace`. It's quick the second time.

vLLM is kept separate from the training environment so that its PyTorch and CUDA versions never conflict with training. Every vLLM start, by `scripts/serve.sh` or by the training loop, runs that installed copy directly, so starting vLLM never downloads or installs anything and does not depend on uv's cache. Setup installs version 0.19.1, which is what the configs use. If you set a different `vllm.version` in a config (or `VLLM_VERSION` for `serve.sh`), that version is installed into `/workspace/.vllm/VERSION` the first time it is used; that needs about 15 GB free, and you can delete the old version's directory afterwards.

## 3. Baseline: how good is the model before training?

```bash
tmux new -d -s vllm 'bash scripts/serve.sh Qwen/Qwen2.5-1.5B-Instruct'   # first start downloads the model
until curl -sf localhost:8000/v1/models >/dev/null; do sleep 10; done     # wait until ready (logs: tmux attach -t vllm)

uv run python -m termrl.rollout --tasks tasks/test_set --k 4 --out runs/baseline/test_set.jsonl
```

This prints pass@1, pass@4, how often episodes ended by submitting vs. running out of turns, and so on (see termrl/agent.py for the different ways an episode can end). Every full conversation is saved in the `.jsonl`, which is the best way to see *why* the model fails.

**Stop the server before you train** (`tmux kill-session -t vllm`, then check `nvidia-smi` shows no process). vLLM holds 85% of GPU memory, and training will run out of memory if it's still up. `iterate.py` starts and stops its own vLLM server, so similarly you must do so too with the given command.

## 4. Generate training tasks with a teacher model

```bash
export TEACHER_BASE_URL="https://api.openai.com/v1" TEACHER_MODEL="gpt-5.6-terra" TEACHER_API_KEY="sk-..."
uv run python -m termrl.generate_tasks --n 5 --out tasks/generated \
    --max-tokens-field max_completion_tokens --max-tokens 16000     # test first
uv run python -m termrl.generate_tasks --n 295 --start 5 --out tasks/generated \
    --max-tokens-field max_completion_tokens --max-tokens 16000
```

Each task comes from a randomly drawn domain × skill × persona × difficulty, and then gets **executed**. A task is kept only if:
* its setup runs;
* its verifier returns a failing exit code before the task is started (i.e.;
* its verifier returns a passing exit code for the teacher's reference solution.

Expect a fair share of tasks to be rejected; the reasons are in `tasks/generated/_rejected/*/rejected_reason.txt`. Add more with `--start 300 --n 300`.

Tips:
* Use a strong teacher (a frontier API model). Weak teachers write verifiers that are broken or too easy.
* Read 10–20 generated tasks before training on them. Verifiers that can be fooled teach the model to fool them.
* Newer OpenAI models (GPT-5.x) need `--max-tokens-field max_completion_tokens` and a large `--max-tokens` (16000), because their hidden reasoning counts toward the limit. Without these flags every request fails.

## 5. (Optional but recommended) warm start from teacher demonstrations

Small models often solve almost nothing at first, which leaves DPPO nothing to learn from (it needs tasks where some attempts succeed). Fix that by first imitating the teacher (the same idea as tmax's "solve at pass@k, then SFT" stage):

```bash
# teacher attempts the tasks (k=2 each)
uv run python -m termrl.rollout --tasks tasks/generated --k 2 --out runs/teacher.jsonl \
    --base-url "$TEACHER_BASE_URL" --model "$TEACHER_MODEL" --api-key-env TEACHER_API_KEY \
    --max-tokens-field max_completion_tokens --max-tokens 16000
# check: the summary must show no llm_error under "finishes"

# keep successful attempts -> SFT data -> LoRA fine-tune + merge
uv run python -m termrl.build_sft runs/teacher.jsonl --out runs/sft/teacher.jsonl --max-per-task 2
uv run python -m termrl.train_sft --model Qwen/Qwen2.5-1.5B-Instruct \
    --data runs/sft/teacher.jsonl --output runs/models/warmstart
```

The warm-started model is saved in runs/models/warmstart/merged, and `configs/dppo.yaml` already starts from it (`base_model: runs/models/warmstart/merged`). If you skip the warm start, set `base_model` to the original model instead (for example `Qwen/Qwen2.5-1.5B-Instruct`).

Note that in this section the same model that wrote the tasks now tries to solve them. The model does not remember the tasks it generated from step 4 because this step starts a new conversation. 

## 6. The RL loop: Divergence Proximal Policy Optimization (DPPO)
Before training, check that there is free disk space (`df -h /workspace`). Training adds rollouts and logs every iteration. uv's cache (`/workspace/.cache/uv`) is often the biggest thing on the disk and is safe to clear: vLLM and the project environment don't need it. Clear it when no `uv` command is running:
```
cd /workspace/term-rl
uv cache clean
df -h /workspace
```

Now, you can start training.

```bash
# base_model in configs/dppo.yaml is the warm-start model from section 5; change it if you skipped that
tmux new -s train 'uv run python -m termrl.iterate configs/dppo.yaml 2>&1 | tee runs/dppo.log'
```

How it works:
* **It learns from failures too.** Every episode gets an advantage of reward minus the average reward of the task's `k` attempts. Successes are pushed up and failures pushed down. Tasks where all attempts succeed or all fail give no signal and are skipped.
* **It uses a divergence trust region instead of PPO clipping.** For each generated token, it compares the probability under the rollout policy (the log-probs vLLM recorded while sampling) with the current policy (Binary-TV: `|mu - p|`). An update is blocked only if that difference exceeds `delta` *and* the update would push it further. Defaults follow the paper's LoRA setup: Binary-TV, delta 0.15, lr 1e-5, 4 optimizer steps per rollout batch, no std normalization of advantages.
* **It takes small, frequent steps.** Each iteration attempts `tasks_per_iter` tasks (32 × 8 episodes by default), then takes 4 optimizer steps. One LoRA adapter, and its optimizer state, carries over across iterations. vLLM serves the base model plus the current adapter, and the adapter is merged into the base only at the end (`runs/dppo/final/merged`).

What to watch in `runs/dppo/metrics.jsonl` (`dppo_steps`) or the log:
* `mean_abs_logp_diff` at step 0 should be small (about 0.01–0.05). It measures how much the trainer and vLLM disagree before any update. A big value means the rebuilt prompts don't match what vLLM saw (check `no_thinking`).
* `masked_frac` should be a few percent or less. If it's large, updates are too aggressive: lower `lr`.
* The `train` summary's `pass@1` should creep up over iterations, and `eval` (every `eval_every` iterations) is the real check.

Each iteration restarts vLLM. `--enforce-eager` in `configs/dppo.yaml` keeps that to about a minute.

To save disk space, only the latest adapter is kept: when an iteration finishes, the model files (adapter weights and optimizer state) of earlier iterations are deleted. Their training logs and rollouts stay in `runs/dppo/iter_N/`.

### Watching training metrics

Everything the loop prints about training and evaluation is also saved as plain text in `runs/dppo/metrics.txt`: each iteration's header (with a timestamp), the test-set summary (`== iter_N eval (test set) ==`) on evaluation iterations, the training-rollout summary, every DPPO optimizer step (loss, masked_frac, mean_ratio, mean_abs_logp_diff, grad_norm) with the batch statistics, the iteration's duration, and the final evaluation. It is appended to, so resumed runs continue in the same file. Read it with `less runs/dppo/metrics.txt`, or follow it live with `tail -f runs/dppo/metrics.txt`.

Every iteration appends a row to `runs/dppo/metrics.jsonl` with the `train` rollout summary (`pass@1`, `mean_reward`, `solved_any`, `finishes`, ...), the `eval` summary when the test set was evaluated, and the DPPO optimizer steps (`dppo_steps`). To print the reward and loss per iteration while training runs:

```bash
jq -c '{it: .iteration, reward: .train.mean_reward, pass1: .train["pass@1"], eval_pass1: .eval["pass@1"],
        loss: ([.dppo_steps[]?.loss] | if length > 0 then add / length else null end)}' runs/dppo/metrics.jsonl
```

To see the same numbers as charts in Weights & Biases, set `enabled: true` in the `wandb:` section of the config and make `WANDB_API_KEY` available on the pod (as a RunPod secret, or run `uv run wandb login` once). Each iteration logs:
* `train/*` and `eval/*`: the rollout summaries, including `train/mean_reward`, `train/pass@1`, `eval/pass@1` and the share of each way episodes ended (`train/finish_submitted`, `train/finish_max_turns`, ...);
* `dppo/*`: optimizer-step averages (`loss`, `masked_frac`, `mean_ratio`, `mean_divergence`) and `dppo/step0_abs_logp_diff`;
* `batch/*`: how much of the batch gave a learning signal (`groups_without_signal`, `episodes_used`, `samples`, `dropped_too_long`).

The final evaluation goes to the run summary as `final_eval/*`. The W&B run id is saved in the run directory, so a resumed run keeps logging to the same W&B run. For the warm start, `train_sft` logs its loss to W&B with `--report-to wandb`.

## 7. Long-horizon tasks

The tasks from the test set and the default generator levels are short: an expert solves most of them in 1–10 commands. Long-horizon training needs tasks that **can't** be solved by one script written up front, plus training settings that leave room for many turns. This section is the whole workflow.

### What makes a task long

Size doesn't: a big input file is still solved by one script. What forces many turns is:
* **discovery**: the agent must look before it can act (which file is wrong, which commit broke the build);
* **dependencies**: later steps need what earlier steps found;
* **chained problems**: each fault only shows up once the previous one is fixed;
* **several requirements** that must all hold at the end (output correct *and* test added *and* committed on a branch).

`tasks/long_test_set/` has the 10 long-horizon tasks from the test set. Two examples:
* `broken-nightly-pipeline`: a git repo whose `make report` fails. Fixing the Makefile reveals a crash on `1,234.50` amounts, and fixing that reveals rows silently dropped for stray whitespace. Then the agent adds a regression test that must fail on the original code, and commits on a branch.
* `inventory-migration`: a SQLite migration fails on duplicate SKUs. The agent has to read a data-policy doc to merge duplicates correctly (including ones that only match after normalising case and whitespace), apply the migration, then fix a report script that the migration's column rename breaks.

The other eight cover investigating an incident across rotated service logs, fixing and releasing a small Python library (version bump, changelog, git tag), repairing a backup job, importing users from three export formats into SQLite, scrubbing leaked credentials from git history, fixing a static site build, auditing server access for departed staff, and making an ML experiment reproducible.

### Milestones and partial credit

A long task's `verify.sh` prints one line per sub-goal, and checks all of them before exiting:

```
MILESTONE make_runs PASS
MILESTONE report_correct FAIL
MILESTONE regression_test FAIL
MILESTONE branch_commit FAIL
```

The exit code still decides whether the task is solved (`solved` in rollout records, used for pass@k). With `partial_credit: 0.5` (or `--partial-credit 0.5` for `termrl.rollout`), an unsolved episode's reward is `0.5 × fraction of milestones passed`. That matters for DPPO: it only learns from tasks whose `k` attempts got different rewards, and a small model rarely solves a long task outright. `validate` checks that every milestone passes after the reference solution; `--min-milestones N` requires at least N.

### Workflow

```bash
# 1. check the long tasks from the test set (also done by scripts/runpod_setup.sh)
uv run python -m termrl.tasks validate tasks/long_test_set --min-milestones 3

# 2. generate long tasks (2-3 domains each, max_turns: 100, >= 3 milestones)
uv run python -m termrl.generate_tasks --difficulty long --n 100 --out tasks/generated_long

# 3. measure them: the teacher attempts each task, then keep tasks it solves in >= 20 turns
uv run python -m termrl.rollout --tasks tasks/generated_long --k 4 --max-turns 100 \
    --out runs/horizon/probe.jsonl \
    --base-url "$TEACHER_BASE_URL" --model "$TEACHER_MODEL" --api-key-env TEACHER_API_KEY
uv run python -m termrl.horizon runs/horizon/probe.jsonl --tasks tasks/generated_long --min-turns 20 --move

# 4. warm-start on the teacher's successful long trajectories (step 5 above, with
#    --max-length 32768 for train_sft), then train with the curriculum config
tmux new -s train 'uv run python -m termrl.iterate configs/long.yaml 2>&1 | tee runs/long.log'
```

`termrl.horizon` prints each task's solve rate, median turns of solved episodes, how often episodes hit `max_turns`, and mean milestone fraction. It moves tasks that are too short to `_short/` and tasks the teacher can't solve to `_unsolved/` (the loader ignores directories starting with `_`). Expect a large share of generated long tasks to be rejected. Read 10–20 of the kept ones before training: long verifiers have more ways to be fooled.

### What `configs/long.yaml` changes

* `max_turns: 100` (a task can lower it in `task.yaml`), `max_tokens: 768` per reply, `max_output_bytes: 3000` per command (head and tail are kept), and a 32K context (`vllm.max_model_len`, `dppo.max_length`). Episodes that overflow the context end with `finish: context_length` and are still verified.
* `partial_credit: 0.5`.
* `curriculum`: each DPPO batch mixes `train_tasks` (short) with `curriculum.long_tasks`, moving from 25% to 75% long over the run. Each pool is cycled through without repeats within a batch.

What to watch: the rollout summaries now include `median_turns_solved`, `milestone_frac` and `mean_reward`. Early on, `milestone_frac` should rise before `pass@1` does. If `finishes` shows many `context_length`, lower `max_output_bytes` or `max_tokens`. If DPPO logs many `dropped_too_long` samples, raise `dppo.max_length` (memory permitting).

Cost: DPPO trains one sample per assistant turn, each with the full prompt so far, so a 100-turn episode costs far more than a 5-turn one. Start with a smaller `tasks_per_iter` if iterations are too slow.

## 8. Using Qwen3.5 (for example Qwen3.5-4B)

termrl can train Qwen3.5 models such as `Qwen/Qwen3.5-4B`. They are published as vision-language checkpoints (architecture `Qwen3_5ForConditionalGeneration`) whose language model mixes Gated DeltaNet (linear attention) and standard attention layers. termrl handles this automatically (`termrl/models.py`):
* it loads and saves the whole checkpoint in its original form, which is the form vLLM serves; only text is ever fed to it, and vLLM skips the vision encoder with `--language-model-only`;
* LoRA goes only on the language model's attention, MLP and Gated DeltaNet projections, which vLLM can serve LoRA on;
* the training environment installs `flash-linear-attention`, the fast kernels for the Gated DeltaNet layers (Transformers falls back to a much slower implementation without them).

Qwen3.5 thinks (`<think>...</think>`) by default. These commands and `configs/qwen35_4b.yaml` turn thinking off everywhere, so the model is trained and evaluated on direct answers.

Requirements: Transformers 5.2 or newer (re-run `bash scripts/runpod_setup.sh` after updating the repo, so the environment is upgraded), a 48 GB GPU such as an A6000, and enough disk: the model is about 10 GB and the warm-started copy another 10 GB, on top of vLLM and the Python environment, so use a network volume of 100 GB or more.

```bash
# Baseline
tmux new -d -s vllm 'bash scripts/serve.sh Qwen/Qwen3.5-4B --language-model-only'
until curl -sf localhost:8000/v1/models >/dev/null; do sleep 10; done
uv run python -m termrl.rollout --tasks tasks/test_set --k 4 --no-thinking \
    --temperature 0.6 --max-tokens 1024 --out runs/baseline/qwen35_4b.jsonl
tmux kill-session -t vllm

# Warm start (the teacher demonstrations from section 5 work for any student model)
uv run python -m termrl.train_sft --model Qwen/Qwen3.5-4B --no-thinking \
    --data runs/sft/teacher.jsonl --output runs/models/warmstart-qwen35-4b

# RL loop
tmux new -s train 'uv run python -m termrl.iterate configs/qwen35_4b.yaml 2>&1 | tee -a runs/qwen35_4b.log'
```

The run's metrics go to `runs/qwen35_4b/` (`metrics.txt`, `metrics.jsonl`), separate from `runs/dppo/`. To skip the warm start, set `base_model: Qwen/Qwen3.5-4B` in `configs/qwen35_4b.yaml`. Other Qwen3.5 sizes work the same way; larger ones need more GPU memory and disk.

## Task format

```
tasks/test_set/count-errors/
  task.yaml     # id, instruction, optional max_turns / command_timeout / tags
  setup.sh      # creates the starting files (runs as the agent user, in its home dir)
  solution.sh   # reference solution, only used for validation
  verify.sh     # exit 0 = solved; runs after the agent finishes
```

Write your own tasks the same way, then check them:

```bash
uv run python -m termrl.tasks validate tasks/mine
```

Rules for good verifiers:
* Recompute expected answers independently: regenerate the input data with the same seed rather than reading files the agent could edit.
* Accept any correct solution, not just the reference one.
* Use `python3 -I` so files in the agent's directory can't hijack Python imports.
* For multi-step tasks, print `MILESTONE <name> PASS|FAIL` for each sub-goal and check all of them before exiting (see [Long-horizon tasks](#8-long-horizon-tasks)).

## How the sandbox works

* Each concurrent episode borrows a user (`termrl0`…`termrl31`) and gets an empty private home directory (mode 700).
* Commands run under `setpriv` with `no_new_privs`, a clean environment (no API keys or HF token), a process limit, a file-size limit and a timeout that kills the whole process group.
* The current directory and exported variables persist between the agent's commands, like a real shell.
* After the agent finishes, all of its processes are killed, and only then is the verifier copied in and run. The agent never sees the verifier or the solution.
* Afterwards the user's files and processes are cleaned up and the user goes back to the pool.

**Limits compared with containers:**
* Tasks can't need root or `apt install`. The generator prompt tells the teacher this.
* The agent can read world-readable system files and **has network access**.
* Agents share the pod's kernel and CPU.

Use a dedicated pod, and keep your secrets in environment variables, not in files.

## Repo layout

```
termrl/sandbox.py         per-episode users, command execution
termrl/tasks.py           task loading + validation
termrl/agent.py           prompt, action parsing, episode loop
termrl/rollout.py         k attempts per task, pass@k summary
termrl/generate_tasks.py  teacher-generated tasks + validation (--difficulty long for long-horizon tasks)
termrl/horizon.py         measure how many turns tasks really take; keep the long ones
termrl/build_sft.py       successful trajectories -> prompt/completion SFT data
termrl/train_sft.py       TRL + PEFT LoRA training, adapter merge
termrl/vllm_server.py     install vLLM once (into /workspace/.vllm), start/stop it
termrl/iterate.py         RL loop (DPPO)
termrl/dppo.py            DPPO advantages, trust-region mask, token samples
termrl/train_dppo.py      one DPPO update on a LoRA adapter
termrl/merge.py           merge a LoRA adapter into its base model
termrl/models.py          load/save models in the form vLLM serves; LoRA targets (Qwen3.5 support)
configs/dppo.yaml         DPPO settings
configs/long.yaml         long-horizon DPPO: 100 turns, 32K context, partial credit, curriculum
configs/qwen35_4b.yaml    DPPO with Qwen3.5-4B (thinking off, text-only vLLM)
scripts/runpod_setup.sh   one-time pod setup (tools, Python env, vLLM, sandbox users)
scripts/serve.sh          serve a model with vLLM
tasks/test_set/           100 tasks from the test set
tasks/long_test_set/      10 long-horizon tasks from the test set, with milestones
tests/                    full loop with a scripted fake model + DPPO math (no GPU needed)
```

Run the tests with `uv run pytest -q tests`. They need root and the sandbox users.

## Troubleshooting

* **`sandbox users are missing`**: re-run `bash scripts/runpod_setup.sh`. This happens after every pod restart.
* **vLLM won't start**: read `runs/.../vllm.log` or the tmux window. CUDA errors usually mean the pod's driver is too old for that vLLM version. Pick a pod with a newer CUDA version (RunPod lets you filter by it) or set `VLLM_VERSION` / `vllm.version` to an older release. If the vLLM installation itself seems broken, reinstall it: `rm -rf /workspace/.vllm/0.19.1 && uv run python -m termrl.vllm_server install`.
* **`No space left on device`**: check with `df -h /workspace` and find what is large with `du -sh /workspace/* /workspace/.cache/* 2>/dev/null | sort -h`. Clear uv's cache (`uv cache clean`, when no `uv` command is running); it's safe because vLLM is installed separately. Installing a new vLLM version needs about 15 GB free and stops with a clear message if there isn't enough. Then re-run the training command; it resumes where it stopped.
* **Out of memory while training**: lower `dppo.max_length` or `lora_r` (for the warm start, `--max-length` of train_sft), or use a smaller model. Make sure vLLM was stopped.
* **Qwen3-style models**: set `no_thinking: true` (or pass `--no-thinking`) unless you want `<think>` reasoning, which needs a larger `max_tokens` and `max_model_len`.
