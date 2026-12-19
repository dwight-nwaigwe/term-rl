"""The RL loop on one GPU pod: DPPO, the algorithm tmax uses.

  Each iteration: serve base model + current LoRA adapter, attempt a batch of tasks
  k times while recording each token's rollout log-prob, then take a few DPPO
  optimizer steps on the adapter. Learns from successes *and* failures:
  advantage = reward - mean reward of the task's k attempts. The adapter and its
  optimizer state carry over between iterations; it's merged into the base at the end.

vLLM is stopped before training so the two can share one GPU; re-running the
same command resumes after the last finished iteration.

Long-horizon options (see configs/long.yaml)
  partial_credit    reward unsolved episodes with partial_credit x fraction of verify.sh milestones
  max_output_bytes  cap on each command's output, so many turns fit in the context window
  curriculum        mix `train_tasks` with `curriculum.long_tasks`, moving the share of
                    long tasks per batch linearly from long_fraction_start to long_fraction_end.

Metrics go to RUN_DIR/metrics.jsonl (one JSON row per iteration), RUN_DIR/metrics.txt (the training and
evaluation summaries printed to the console, as plain text) and, with `wandb: {enabled: true}` in the config, to
Weights & Biases (needs WANDB_API_KEY in the environment or a prior `wandb login`).

Usage:  python -m termrl.iterate configs/dppo.yaml   |   configs/long.yaml
"""

from __future__ import annotations

import argparse
import asyncio
import json
import random
import shutil
import subprocess
import sys
import time
import uuid
from pathlib import Path

import yaml

from .llm import make_llm
from .rollout import format_summary, run_rollouts, summarize
from .sandbox import UserPool
from .tasks import load_tasks
from .vllm_server import VLLMServer


def log_metrics(path: Path, row: dict) -> None:
    with path.open("a") as f:
        f.write(json.dumps(row) + "\n")


TEXT_LOG: Path | None = None  # RUN_DIR/metrics.txt, set in main()


def log_text(text: str, stamp: bool = False) -> None:
    """Print `text` and append it to RUN_DIR/metrics.txt."""
    print(text, flush=True)
    if TEXT_LOG is not None:
        body = text.lstrip("\n")
        lead = text[: len(text) - len(body)]  # keep leading blank lines before the timestamp
        with TEXT_LOG.open("a") as f:
            f.write(lead + (f"[{time.strftime('%Y-%m-%d %H:%M:%S')}] " if stamp else "") + body + "\n")


def format_dppo_steps(steps: list[dict], batch: dict | None) -> str:
    lines = ["== DPPO update =="]
    for s in steps:
        lines.append(f"  step {s['step']}: loss={s['loss']:+.5f} masked_frac={s['masked_frac']:.3f} mean_ratio={s['mean_ratio']:.4f} "
                     f"mean_abs_logp_diff={s['mean_abs_logp_diff']:.4f} grad_norm={s.get('grad_norm', float('nan')):.4f} "
                     f"tokens={s['tokens']}")
    for k, v in (batch or {}).items():
        lines.append(f"  {k:>27}: {v}")
    return "\n".join(lines)


class WandbLogger:
    """Optional Weights & Biases logging, configured by the `wandb:` section of the config.

    The run id is saved in RUN_DIR, so a resumed training run keeps logging to the same W&B run.
    """

    def __init__(self, cfg: dict, run_dir: Path):
        w = cfg.get("wandb") or {}
        self.run = None
        if not w.get("enabled"):
            return
        try:
            import wandb
        except ImportError:
            sys.exit("wandb.enabled is true but wandb is not installed: run `uv sync --extra train`")
        id_file = run_dir / "wandb_run_id.txt"
        run_id = id_file.read_text().strip() if id_file.exists() else uuid.uuid4().hex[:8]
        id_file.write_text(run_id)
        self.run = wandb.init(project=w.get("project", "termrl"), entity=w.get("entity"), name=w.get("name") or run_dir.name,
                              id=run_id, resume="allow", config=cfg, dir=str(run_dir))
        self.run.define_metric("iteration")
        self.run.define_metric("*", step_metric="iteration")
        print(f"Logging to Weights & Biases: {self.run.url or run_dir / 'wandb'}")

    def log(self, iteration: int, res: dict, steps: list[dict] | None = None, batch: dict | None = None) -> None:
        if not self.run:
            return
        row = {"iteration": iteration}
        for split in ("train", "eval"):
            for k, v in (res.get(split) or {}).items():
                if isinstance(v, (int, float)):
                    row[f"{split}/{k}"] = v
                elif k == "finishes":
                    total = sum(v.values()) or 1
                    row.update({f"{split}/finish_{name}": n / total for name, n in v.items()})
        if steps:
            for k in ("loss", "masked_frac", "mean_ratio", "mean_abs_logp_diff", "mean_divergence"):
                vals = [s[k] for s in steps if k in s]
                if vals:
                    row[f"dppo/{k}"] = sum(vals) / len(vals)
            if "mean_abs_logp_diff" in steps[0]:
                row["dppo/step0_abs_logp_diff"] = steps[0]["mean_abs_logp_diff"]
        for k, v in (batch or {}).items():
            if isinstance(v, (int, float)):
                row[f"batch/{k}"] = v
        self.run.log(row)

    def log_final(self, res: dict) -> None:
        if not self.run:
            return
        for k, v in (res.get("eval") or {}).items():
            if isinstance(v, (int, float)):
                self.run.summary[f"final_eval/{k}"] = v
        self.run.finish()


def make_server(cfg: dict, model: str, it_dir: Path, lora_path: str | None = None, rl: bool = False) -> VLLMServer:
    v = cfg["vllm"]
    return VLLMServer(
        model, port=v["port"], version=v["version"], gpu_memory_utilization=v["gpu_memory_utilization"],
        max_model_len=v["max_model_len"], tensor_parallel_size=v["tensor_parallel_size"],
        extra_args=v.get("extra_args", []), log_path=it_dir / "vllm.log",
        lora_path=lora_path, max_lora_rank=cfg.get("dppo", {}).get("lora_r", 64), plain_sampling=rl,
    )


def collect(cfg: dict, server: VLLMServer, it_dir: Path, train_tasks, eval_tasks, pool, logprobs: bool = False) -> dict:
    async def rollouts(tasks, **kw):
        # One client per event loop: an HTTP client must be used and closed in the asyncio.run() that created it.
        llm = make_llm(server.base_url, server.served_name, no_thinking=cfg.get("no_thinking", False), logprobs=logprobs)
        try:
            return await run_rollouts(tasks, llm, pool, **kw)
        finally:
            await llm.client.close()

    ep = dict(
        max_turns=cfg["max_turns"], max_tokens=cfg["max_tokens"], command_timeout=cfg["command_timeout"], model_name=str(it_dir),
        partial_credit=cfg.get("partial_credit", 0.0), max_output_bytes=cfg.get("max_output_bytes", 8000),
    )
    out = {}
    with server:
        if eval_tasks:
            recs = asyncio.run(rollouts(eval_tasks, k=cfg["eval_k"], out_path=it_dir / "eval.jsonl", temperature=cfg["eval_temperature"], **ep))
            out["eval"] = summarize(recs)
            log_text("\n" + format_summary(out["eval"], f"{it_dir.name} eval (test set)"))
        if train_tasks:
            recs = asyncio.run(rollouts(train_tasks, k=cfg["k"], out_path=it_dir / "train_rollouts.jsonl", temperature=cfg["temperature"], **ep))
            out["train"] = summarize(recs)
            log_text("\n" + format_summary(out["train"], f"{it_dir.name} train rollouts"))
    return out


def last_done(run_dir: Path, iterations: int) -> tuple[int, dict]:
    start, state = 0, {}
    for i in range(iterations):
        f = run_dir / f"iter_{i}" / "done.json"
        if f.exists():
            start, state = i + 1, json.loads(f.read_text())
    return start, state


# ----------------------------------------------------------------------------- DPPO
KEEP_IN_OLD_ADAPTERS = {"dppo_log.jsonl", "batch_stats.json"}


def remove_old_adapters(run_dir: Path, current: str | None) -> None:
    """Delete the model files of every iteration's adapter except `current`, to save disk space.

    Only the small training logs (dppo_log.jsonl, batch_stats.json) of old iterations are kept.
    """
    keep = Path(current).resolve() if current else None
    freed = 0
    for d in run_dir.glob("iter_*/adapter"):
        if keep is not None and d.resolve() == keep:
            continue
        for f in d.iterdir():
            if f.name in KEEP_IN_OLD_ADAPTERS:
                continue
            if f.is_dir():
                freed += sum(p.stat().st_size for p in f.rglob("*") if p.is_file())
                shutil.rmtree(f)
            else:
                freed += f.stat().st_size
                f.unlink()
    if freed:
        print(f"Removed old adapters ({freed / 1e9:.2f} GB)", flush=True)


def task_batch(order: list, i: int, n: int) -> list:
    n = min(n, len(order))
    return [order[(i * n + j) % len(order)] for j in range(n)]


def long_fraction(cfg: dict, i: int) -> float:
    c = cfg.get("curriculum") or {}
    start = c.get("long_fraction_start", 0.0)
    end = c.get("long_fraction_end", start)
    n = cfg["iterations"]
    return start if n <= 1 else start + (end - start) * i / (n - 1)


def curriculum_batch(short: list, long: list, cfg: dict, i: int, n: int) -> list:
    """Batch i: about long_fraction(i) * n long tasks, the rest short; no task twice in a batch.

    Each pool is cycled through in order across iterations, so every task gets used before any repeats.
    If one pool is too small for its share, the other fills the gap.
    """
    if not long:
        return task_batch(short, i, n)
    if not short:
        return task_batch(long, i, n)
    n = min(n, len(short) + len(long))
    long_used = short_used = 0
    for j in range(i + 1):
        n_long = min(round(long_fraction(cfg, j) * n), len(long))
        n_short = min(n - n_long, len(short))
        n_long = n - n_short  # top up from the long pool if the short pool is too small
        if j < i:
            long_used, short_used = long_used + n_long, short_used + n_short
    picked = [long[(long_used + k) % len(long)] for k in range(n_long)]
    picked += [short[(short_used + k) % len(short)] for k in range(n_short)]
    return picked


def run_dppo(cfg, run_dir, metrics, train_tasks, eval_tasks, pool, long_tasks=(), wb=None) -> str:
    d = cfg["dppo"]
    base = cfg["base_model"]
    order = list(train_tasks)
    random.Random(cfg.get("seed", 0)).shuffle(order)
    long_order = list(long_tasks)
    random.Random(cfg.get("seed", 0) + 1).shuffle(long_order)
    eval_every = cfg.get("eval_every", 5)

    start_it, state = last_done(run_dir, cfg["iterations"])
    adapter = state.get("adapter")
    if start_it:
        log_text(f"Resuming from iteration {start_it} with adapter {adapter}", stamp=True)
        remove_old_adapters(run_dir, adapter)

    for i in range(start_it, cfg["iterations"]):
        it_dir = run_dir / f"iter_{i}"
        it_dir.mkdir(exist_ok=True)
        t0 = time.time()
        batch = curriculum_batch(order, long_order, cfg, i, d["tasks_per_iter"])
        do_eval = bool(eval_tasks) and i % eval_every == 0
        n_long = len({t.id for t in long_order} & {t.id for t in batch})
        extra = f" ({n_long} long)" if long_order else ""
        log_text(f"\n######## DPPO iteration {i}: adapter={adapter}, {len(batch)} tasks{extra} x {cfg['k']}", stamp=True)
        res = collect(cfg, make_server(cfg, base, it_dir, lora_path=adapter, rl=True), it_dir,
                      batch, eval_tasks if do_eval else [], pool, logprobs=True)

        out = it_dir / "adapter"
        cmd = [
            sys.executable, "-m", "termrl.train_dppo",
            "--base-model", base, "--rollouts", str(it_dir / "train_rollouts.jsonl"), "--adapter-out", str(out),
            "--divergence", d["divergence"], "--lr", str(d["lr"]), "--updates", str(d["updates"]),
            "--max-length", str(d["max_length"]), "--lora-r", str(d["lora_r"]), "--lora-alpha", str(d["lora_alpha"]),
            "--seed", str(i),
        ]
        if d.get("delta") is not None:
            cmd += ["--delta", str(d["delta"])]
        if adapter:
            cmd += ["--adapter-in", adapter]
        if cfg.get("no_thinking"):
            cmd += ["--no-thinking"]
        print("Training:", " ".join(cmd), flush=True)
        subprocess.run(cmd, check=True)
        if (out / "adapter_config.json").exists():
            adapter = str(out)
        else:
            log_text("No update this iteration (no task had both successes and failures).")
        log_steps = [json.loads(l) for l in (out / "dppo_log.jsonl").read_text().splitlines()] if (out / "dppo_log.jsonl").exists() else []
        stats_file = out / "batch_stats.json"
        batch_stats = json.loads(stats_file.read_text()) if stats_file.exists() else None
        if log_steps:
            log_text("\n" + format_dppo_steps(log_steps, batch_stats))
        log_metrics(metrics, {"iteration": i, "adapter": adapter, **res, "dppo_steps": log_steps})
        if wb:
            wb.log(i, res, log_steps, batch_stats)
        (it_dir / "done.json").write_text(json.dumps({"adapter": adapter}))
        remove_old_adapters(run_dir, adapter)
        log_text(f"Iteration {i} done in {(time.time() - t0) / 60:.1f} min", stamp=True)

    if not adapter:
        print("No adapter was trained.")
        return base
    final_merged = run_dir / "final" / "merged"
    marker = run_dir / "final" / "merged_from.txt"
    if not (final_merged / "config.json").exists() or not marker.exists() or marker.read_text() != adapter:
        shutil.rmtree(final_merged, ignore_errors=True)
        subprocess.run([sys.executable, "-m", "termrl.merge", "--base", base, "--adapter", adapter, "--out", str(final_merged)], check=True)
        marker.write_text(adapter)
    return str(final_merged)


# ----------------------------------------------------------------------------- main
def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("config")
    args = ap.parse_args()
    cfg = yaml.safe_load(Path(args.config).read_text())

    run_dir = Path(cfg["run_dir"])
    run_dir.mkdir(parents=True, exist_ok=True)
    (run_dir / "config.yaml").write_text(yaml.safe_dump(cfg, sort_keys=False))
    metrics = run_dir / "metrics.jsonl"
    global TEXT_LOG
    TEXT_LOG = run_dir / "metrics.txt"

    train_tasks = load_tasks(*cfg["train_tasks"]) if cfg.get("train_tasks") else []
    long_dirs = (cfg.get("curriculum") or {}).get("long_tasks") or []
    long_tasks = load_tasks(*long_dirs) if long_dirs else []
    eval_tasks = load_tasks(*cfg["eval_tasks"]) if cfg.get("eval_tasks") else []
    for name, a, b in [("train", train_tasks, eval_tasks), ("curriculum.long_tasks", long_tasks, eval_tasks),
                       ("train and curriculum.long_tasks", train_tasks, long_tasks)]:
        overlap = {t.id for t in a} & {t.id for t in b}
        if overlap:
            sys.exit(f"{name} overlap{'' if 'and' in name else ' with eval tasks'}: {sorted(overlap)[:5]}")
    if not train_tasks and not long_tasks:
        sys.exit("no training tasks: set train_tasks and/or curriculum.long_tasks")
    log_text(f"\nDPPO ({args.config}): {len(train_tasks)} train tasks, {len(long_tasks)} long train tasks, {len(eval_tasks)} eval tasks", stamp=True)
    pool = UserPool(cfg["concurrency"])
    wb = WandbLogger(cfg, run_dir)

    model_path = run_dppo(cfg, run_dir, metrics, train_tasks, eval_tasks, pool, long_tasks, wb)

    final_dir = run_dir / "final"
    final_dir.mkdir(exist_ok=True)
    done_marker = final_dir / "eval_done.txt"
    tag = f"{model_path}@{cfg['iterations']}"
    if eval_tasks and not (done_marker.exists() and done_marker.read_text() == tag):
        (final_dir / "eval.jsonl").unlink(missing_ok=True)
        # Same sampling settings as the per-iteration evals, so the numbers are comparable.
        res = collect(cfg, make_server(cfg, model_path, final_dir, rl=True), final_dir, [], eval_tasks, pool)
        log_metrics(metrics, {"iteration": "final", "model": model_path, **res})
        wb.log_final(res)
        done_marker.write_text(tag)
    log_text(f"\nFinal model: {model_path}\nMetrics: {metrics} and {TEXT_LOG}", stamp=True)


if __name__ == "__main__":
    main()
