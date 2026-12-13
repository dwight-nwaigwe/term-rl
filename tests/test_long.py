"""Long-horizon additions: milestones, partial credit, curriculum, horizon filter, long-task generation.

The sandbox tests need root and sandbox users:  python -m termrl.sandbox setup --users 4
"""

import asyncio
import os
import random
from pathlib import Path
from types import SimpleNamespace

import pytest

from termrl import generate_tasks as gen
from termrl.horizon import classify, task_stats
from termrl.iterate import curriculum_batch, long_fraction
from termrl.llm import Reply
from termrl.rollout import solved, summarize
from termrl.tasks import load_tasks, milestone_fraction, parse_milestones

ROOT = Path(__file__).resolve().parents[1]
needs_sandbox = pytest.mark.skipif(
    os.geteuid() != 0 or not __import__("termrl.sandbox", fromlist=["user_exists"]).user_exists("termrl3"),
    reason="needs root + sandbox users",
)


# ----------------------------------------------------------------------------- milestones
def test_parse_milestones():
    out = "noise\nMILESTONE build PASS\nMILESTONE report_ok FAIL  \nMILESTONE bad name PASS\nMILESTONE build FAIL\n"
    assert parse_milestones(out) == {"build": False, "report_ok": False}  # last value wins; names have no spaces
    assert parse_milestones("MILESTONE a PASS\nMILESTONE b PASS\nMILESTONE c FAIL") == {"a": True, "b": True, "c": False}
    assert milestone_fraction({"a": True, "b": True, "c": False}) == pytest.approx(2 / 3)
    assert milestone_fraction({}) is None


def test_summarize_uses_solved_not_partial_reward():
    recs = [
        {"task_id": "t", "reward": 1.0, "solved": 1.0, "n_turns": 30, "milestone_frac": 1.0, "finish": "submitted"},
        {"task_id": "t", "reward": 0.25, "solved": 0.0, "n_turns": 50, "milestone_frac": 0.5, "finish": "max_turns"},
        {"task_id": "u", "reward": 0.0, "n_turns": 4, "finish": "submitted"},  # old record: no `solved` field
    ]
    s = summarize(recs)
    assert s["pass@1"] == pytest.approx(0.25)  # task t: 1/2, task u: 0/1
    assert s["solved_any"] == 0.5 and s["median_turns_solved"] == 30.0
    assert s["milestone_frac"] == pytest.approx(0.75) and s["mean_reward"] == pytest.approx(1.25 / 3)
    assert solved({"reward": 1.0}) == 1.0 and solved({"reward": 0.5}) == 0.0


# ----------------------------------------------------------------------------- curriculum
def test_curriculum_batches():
    short = [SimpleNamespace(id=f"s{i}") for i in range(10)]
    long = [SimpleNamespace(id=f"l{i}") for i in range(5)]
    cfg = {"iterations": 5, "curriculum": {"long_fraction_start": 0.25, "long_fraction_end": 0.75}}
    assert long_fraction(cfg, 0) == 0.25 and long_fraction(cfg, 4) == 0.75
    batches = [[t.id for t in curriculum_batch(short, long, cfg, i, 8)] for i in range(5)]
    for b in batches:
        assert len(b) == 8 and len(set(b)) == 8  # full batches, no task twice
    assert sum(x.startswith("l") for x in batches[0]) == 2
    assert sum(x.startswith("l") for x in batches[4]) == 5  # wants 6, only 5 long tasks: short pool fills the gap
    # Every long task is used before any repeats.
    assert sorted(batches[0] + batches[1])[:5] == ["l0", "l1", "l2", "l3", "l4"]
    # No curriculum: identical to the old round-robin batches.
    assert [t.id for t in curriculum_batch(short, [], cfg, 1, 4)] == ["s4", "s5", "s6", "s7"]


# ----------------------------------------------------------------------------- horizon filter
def test_horizon_classification():
    def rec(tid, ok, turns):
        return {"task_id": tid, "reward": float(ok), "solved": float(ok), "n_turns": turns, "finish": "submitted"}

    recs = [rec("long", 1, 30), rec("long", 1, 26), rec("long", 0, 100),
            rec("short", 1, 4), rec("short", 1, 6),
            rec("hard", 0, 100), rec("hard", 0, 100)]
    st = task_stats(recs)
    assert st["long"]["median_turns_solved"] == 28.0 and st["long"]["solve_rate"] == pytest.approx(2 / 3)
    verdicts = {t: classify(s, min_turns=20, min_solve_rate=0.25) for t, s in st.items()}
    assert verdicts == {"long": "keep", "short": "short", "hard": "unsolved"}


# ----------------------------------------------------------------------------- generator
def test_default_generation_distribution_is_unchanged():
    # Same RNG calls as before the long level existed, so --seed/--start runs are reproducible.
    for i in range(50):
        r1, r2 = random.Random(i), random.Random(i)
        old_diff = r1.choices(["easy", "medium", "hard"], weights=[3, 4, 3])[0]
        old = (old_diff, r1.choice(gen.DOMAINS), r1.choice(gen.SKILLS), r1.choice(gen.PERSONAS))
        new = gen.sample_spec(r2)
        assert old == (new["difficulty"], new["domain"], new["skill"], new["persona"])


def test_long_spec_and_prompt(tmp_path):
    spec = gen.sample_spec(random.Random(3), ["long"])
    assert spec["difficulty"] == "long" and " + " in spec["domain"] and " + " in spec["skill"]
    prompt = gen.build_prompt(spec)
    assert "LONG TASK rules" in prompt and "MILESTONE <name> PASS" in prompt
    assert "LONG TASK" not in gen.build_prompt(gen.sample_spec(random.Random(3), ["easy"]))
    obj = {"slug": "My Task", "instruction": "Do it.", "setup_sh": "true", "solution_sh": "true", "verify_sh": "false"}
    d = gen.write_task(obj, spec, tmp_path, max_turns=90)
    task = load_tasks(tmp_path)[0]
    assert task.max_turns == 90 and task.tags[0] == "long" and len(task.tags) >= 5 and d.name.startswith("my-task-")


# ----------------------------------------------------------------------------- sandbox: long tasks from the test set
class ScriptedLLM:
    def __init__(self, script):
        self.script = script

    async def chat(self, messages, temperature=1.0, max_tokens=2048):
        n = sum(m["role"] == "assistant" for m in messages)
        return Reply(text=self.script[min(n, len(self.script) - 1)], finish_reason="stop")


@needs_sandbox
def test_long_test_set_tasks_validate():
    from termrl.sandbox import UserPool
    from termrl.tasks import validate_many

    results = asyncio.run(validate_many(load_tasks(ROOT / "tasks/long_test_set"), UserPool(4), min_milestones=3))
    assert results and all(ok for _, ok, _ in results), [(t.id, why) for t, ok, why in results if not ok]
    assert all("0 pass initially" in why for _, _, why in results)


@needs_sandbox
def test_long_task_reference_solution_and_partial_credit():
    from termrl.agent import run_episode
    from termrl.sandbox import UserPool

    task = next(t for t in load_tasks(ROOT / "tasks/long_test_set") if t.id == "inventory-migration")
    # Reference solution split over several turns: the agent loop keeps shell state between them.
    cmds = ["cd inventory && python3 scripts/migrate.py", "cat docs/DATA_POLICY.md", "cd .. && " + task.solution]
    script = [f"<bash>\n{c}\n</bash>" for c in cmds] + ["<submit/>"]
    rec = asyncio.run(run_episode(task, ScriptedLLM(script), UserPool(1), max_turns=10, partial_credit=0.5))
    assert rec["solved"] == 1.0 and rec["reward"] == 1.0 and rec["n_turns"] == 4, rec["verify_output"]
    assert rec["milestones"] and all(rec["milestones"].values())

    # Naive attempt: merge exact duplicates only, apply the migration, stop. 1 of 5 milestones.
    naive = ("cd inventory && python3 -c \"import sqlite3; c = sqlite3.connect('inventory.db'); "
             "c.execute('DELETE FROM items WHERE id NOT IN (SELECT MIN(id) FROM items GROUP BY sku)'); c.commit()\" "
             "&& python3 scripts/migrate.py")
    script = [f"<bash>\n{naive}\n</bash>", "<submit/>"]
    rec = asyncio.run(run_episode(task, ScriptedLLM(script), UserPool(1), max_turns=5, partial_credit=0.5))
    assert rec["solved"] == 0.0 and rec["milestones"]["migration_applied"] is True
    assert rec["milestone_frac"] == pytest.approx(0.2) and rec["reward"] == pytest.approx(0.1)
    rec = asyncio.run(run_episode(task, ScriptedLLM(script), UserPool(1), max_turns=5))  # default: binary reward
    assert rec["reward"] == 0.0


@needs_sandbox
def test_pipeline_task_partial_progress_and_small_output_cap():
    from termrl.agent import run_episode
    from termrl.sandbox import UserPool

    task = next(t for t in load_tasks(ROOT / "tasks/long_test_set") if t.id == "broken-nightly-pipeline")
    # Fix the two crashes but not the silent row drop: make runs, but the report is wrong.
    fix = ("cd pipeline && sed -i 's#src/ingest.py#src/load.py#g' Makefile && "
           "sed -i 's/return float(text)/return float(text.replace(\",\", \"\"))/' src/aggregate.py && make report")
    script = ["<bash>\ncat pipeline/data/sales_raw.csv\n</bash>", f"<bash>\n{fix}\n</bash>", "<submit/>"]
    rec = asyncio.run(run_episode(task, ScriptedLLM(script), UserPool(1), max_turns=6, partial_credit=0.5, max_output_bytes=1000))
    assert rec["milestones"] == {"make_runs": True, "report_correct": False, "regression_test": False, "branch_commit": False}
    assert rec["reward"] == pytest.approx(0.125) and rec["solved"] == 0.0
    first_obs = rec["messages"][3]["content"]
    assert "omitted" in first_obs and len(first_obs) < 1300  # 600-row CSV cut to head + tail


@needs_sandbox
def test_validate_rejects_inconsistent_milestones(tmp_path):
    from termrl.sandbox import UserPool
    from termrl.tasks import load_task, validate_task

    def make(name, verify):
        d = tmp_path / name
        d.mkdir()
        (d / "task.yaml").write_text(f"id: {name}\ninstruction: write done.txt\n")
        (d / "solution.sh").write_text("touch done.txt\n")
        (d / "verify.sh").write_text(verify)
        return load_task(d)

    pool = UserPool(2)
    # exits 0 after the solution, but reports a failing milestone
    t = make("lying", 'echo "MILESTONE a PASS"; echo "MILESTONE b FAIL"; [ -f done.txt ]\n')
    ok, why = asyncio.run(validate_task(t, pool))
    assert not ok and "milestones fail" in why
    # stops printing milestones at the first failure, so the sets differ before/after
    t = make("early_exit", '[ -f done.txt ] || { echo "MILESTONE a FAIL"; exit 1; }\necho "MILESTONE a PASS"; echo "MILESTONE b PASS"\n')
    ok, why = asyncio.run(validate_task(t, pool))
    assert not ok and "different milestones" in why
    # too few milestones
    t = make("few", 'f=FAIL; [ -f done.txt ] && f=PASS; echo "MILESTONE a $f"; [ $f = PASS ]\n')
    assert asyncio.run(validate_task(t, pool))[0]
    ok, why = asyncio.run(validate_task(t, pool, min_milestones=3))
    assert not ok and "at least 3" in why
