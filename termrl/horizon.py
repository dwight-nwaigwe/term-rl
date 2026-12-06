"""Measure how long tasks really are, and keep only the long ones.

Validation proves a task is solvable, not that it takes many steps: a task described
as "multi-stage" is often solved by a strong model in 3 commands. Run a capable model
(usually the teacher) on the candidate tasks, then filter on what actually happened.

Example
-------
# 1. probe: teacher attempts each candidate task 4 times with a generous turn budget
python -m termrl.rollout --tasks tasks/generated_long --k 4 --max-turns 100 \\
    --out runs/horizon/probe.jsonl \\
    --base-url "$TEACHER_BASE_URL" --model "$TEACHER_MODEL" --api-key-env TEACHER_API_KEY

# 2. report, then move rejects to tasks/generated_long/_short and _unsolved (ignored by the loader)
python -m termrl.horizon runs/horizon/probe.jsonl --tasks tasks/generated_long --min-turns 20 --move

A task is kept when
  * the probe model solved it at least --min-solve-rate of the time (else it may be broken
    or far too hard for training), and
  * the median number of turns of its *solved* episodes is >= --min-turns.
"""

from __future__ import annotations

import argparse
import json
import shutil
from collections import defaultdict
from pathlib import Path
from statistics import median

from .rollout import read_jsonl, solved
from .tasks import load_tasks


def task_stats(records: list[dict]) -> dict[str, dict]:
    by_task: dict[str, list[dict]] = defaultdict(list)
    for r in records:
        if r.get("reward") is not None:
            by_task[r["task_id"]].append(r)
    out = {}
    for tid, recs in sorted(by_task.items()):
        wins = [r for r in recs if solved(r)]
        fracs = [r["milestone_frac"] for r in recs if r.get("milestone_frac") is not None]
        out[tid] = {
            "episodes": len(recs),
            "solve_rate": len(wins) / len(recs),
            "median_turns_solved": float(median(r.get("n_turns", 0) for r in wins)) if wins else None,
            "median_turns_all": float(median(r.get("n_turns", 0) for r in recs)),
            "hit_max_turns": sum(r.get("finish") == "max_turns" for r in recs),
            "milestone_frac": sum(fracs) / len(fracs) if fracs else None,
        }
    return out


def classify(st: dict, min_turns: float, min_solve_rate: float) -> str:
    if st["solve_rate"] < min_solve_rate or st["median_turns_solved"] is None:
        return "unsolved"
    if st["median_turns_solved"] < min_turns:
        return "short"
    return "keep"


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("rollouts", nargs="+", help="probe rollout .jsonl files")
    ap.add_argument("--tasks", nargs="*", default=[], help="task dirs the probe ran on (needed for --move)")
    ap.add_argument("--min-turns", type=float, default=20, help="minimum median turns of solved episodes")
    ap.add_argument("--min-solve-rate", type=float, default=0.25, help="minimum fraction of probe episodes solved")
    ap.add_argument("--move", action="store_true", help="move rejected tasks into <task root>/_short or _unsolved")
    ap.add_argument("--json", type=Path, default=None, help="also write per-task stats here")
    args = ap.parse_args()

    records = [r for f in args.rollouts for r in read_jsonl(f)]
    stats = task_stats(records)
    if not stats:
        raise SystemExit("no scored episodes in the given files")

    verdicts = {tid: classify(st, args.min_turns, args.min_solve_rate) for tid, st in stats.items()}
    print(f"{'task':<48} {'solve':>5} {'turns(solved)':>13} {'turns(all)':>10} {'max_turns':>9} {'milestones':>10}  verdict")
    for tid, st in stats.items():
        mt = "-" if st["median_turns_solved"] is None else f"{st['median_turns_solved']:.0f}"
        mf = "-" if st["milestone_frac"] is None else f"{st['milestone_frac']:.2f}"
        print(f"{tid[:48]:<48} {st['solve_rate']:>5.2f} {mt:>13} {st['median_turns_all']:>10.0f} "
              f"{st['hit_max_turns']:>9} {mf:>10}  {verdicts[tid]}")
    counts = {v: sum(x == v for x in verdicts.values()) for v in ("keep", "short", "unsolved")}
    print(f"\n{counts['keep']} keep, {counts['short']} too short (< {args.min_turns:g} turns), "
          f"{counts['unsolved']} unsolved (< {args.min_solve_rate:g} solve rate)")

    if args.json:
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps({tid: {**st, "verdict": verdicts[tid]} for tid, st in stats.items()}, indent=2))

    if args.move:
        if not args.tasks:
            raise SystemExit("--move needs --tasks")
        moved = 0
        for root in args.tasks:
            for t in load_tasks(root):
                v = verdicts.get(t.id)
                if v in ("short", "unsolved"):
                    dest = Path(root) / f"_{v}" / t.path.name
                    dest.parent.mkdir(parents=True, exist_ok=True)
                    shutil.rmtree(dest, ignore_errors=True)
                    shutil.move(str(t.path), dest)
                    moved += 1
        print(f"Moved {moved} tasks out of the training set.")


if __name__ == "__main__":
    main()
