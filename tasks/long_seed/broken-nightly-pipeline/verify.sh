# Milestones are all checked and printed; exit 0 only if every one passes.
ALL="make_runs report_correct regression_test branch_commit"
failed=0
ms() { echo "MILESTONE $1 $2"; [ "$2" = PASS ] || failed=1; }
cd pipeline 2>/dev/null || { echo "pipeline/ missing"; for m in $ALL; do ms $m FAIL; done; exit 1; }
REPO=$PWD
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# Work on a copy so leftover build/ or out/ files can't fake a result.
cp -a "$REPO" "$W/repo" && cd "$W/repo" && rm -rf build out

# 1. make report runs from scratch
if timeout 120 make report >"$W/make.log" 2>&1 && [ -f out/report.csv ]; then
  ms make_runs PASS
else
  echo "make report failed:"; tail -5 "$W/make.log"; ms make_runs FAIL
fi

# 2. report is correct, computed independently from regenerated input data
if [ -f out/report.csv ] && python3 -I - "$W/repo" <<'EOF'
import csv, io, random, sys
from collections import defaultdict
from decimal import Decimal
from pathlib import Path

repo = Path(sys.argv[1])
rng = random.Random(7)
regions = ["East", "North", "South", "West"]
buf = io.StringIO(newline="")
w = csv.writer(buf)
w.writerow(["date", "region", "amount"])
totals = defaultdict(Decimal)
for i in range(600):
    region = rng.choice(regions)
    if rng.random() < 0.12:
        region = rng.choice([region + " ", " " + region, region + "  "])
    cents = rng.randint(500, 250000)
    amount = f"{cents // 100:,}.{cents % 100:02d}"
    w.writerow([f"2024-05-{1 + i % 28:02d}", region, amount])
    totals[region.strip()] += Decimal(cents) / 100
if (repo / "data/sales_raw.csv").read_bytes() != buf.getvalue().encode():
    sys.exit("data/sales_raw.csv was modified")
want = ["region,total"] + [f"{r},{totals[r]:.2f}" for r in sorted(totals)]
got = [l.rstrip() for l in (repo / "out/report.csv").read_text().splitlines() if l.strip()]
if got != want:
    sys.exit(f"report.csv differs from the expected totals:\n got: {got}\nwant: {want}")
EOF
then ms report_correct PASS; else ms report_correct FAIL; fi

# 3. make test passes, original tests kept, and the suite catches the original bugs
reg=PASS
for t in test_drops_rows_without_amount test_keeps_valid_rows test_totals_per_region; do
  grep -rqs "def $t" tests/ || { echo "existing test $t was removed"; reg=FAIL; }
done
timeout 120 make test >"$W/test.log" 2>&1 || { echo "make test fails:"; tail -5 "$W/test.log"; reg=FAIL; }
cp -a "$W/repo" "$W/buggy" && rm -rf "$W/buggy/build" "$W/buggy/out"
cat > "$W/buggy/src/clean.py" <<'EOF'
"""Stage 2: drop malformed rows and unknown regions."""
import csv
import sys

REGIONS = {"East", "North", "South", "West"}


def clean_rows(rows):
    for row in rows:
        if not row.get("region") or not row.get("amount"):
            continue
        if row["region"] not in REGIONS:
            continue
        yield row


def clean(src, dst):
    with open(src, newline="") as fin, open(dst, "w", newline="") as fout:
        reader = csv.DictReader(fin)
        writer = csv.DictWriter(fout, fieldnames=reader.fieldnames)
        writer.writeheader()
        writer.writerows(clean_rows(reader))


if __name__ == "__main__":
    clean(sys.argv[1], sys.argv[2])
EOF
cat > "$W/buggy/src/aggregate.py" <<'EOF'
"""Stage 3: total sales per region."""
import csv
import sys
from collections import defaultdict


def parse_amount(text):
    return float(text)


def totals(rows):
    out = defaultdict(float)
    for row in rows:
        out[row["region"].strip()] += parse_amount(row["amount"])
    return dict(out)


def aggregate(src, dst):
    with open(src, newline="") as fin:
        result = totals(csv.DictReader(fin))
    with open(dst, "w", newline="") as fout:
        w = csv.writer(fout)
        w.writerow(["region", "total"])
        for region in sorted(result):
            w.writerow([region, f"{result[region]:.2f}"])


if __name__ == "__main__":
    aggregate(sys.argv[1], sys.argv[2])
EOF
if (cd "$W/buggy" && timeout 120 python3 -m unittest discover -s tests -q >/dev/null 2>&1); then
  echo "the test suite still passes on the original buggy src/ code: no regression test"; reg=FAIL
fi
ms regression_test $reg

# 4. committed on fix/nightly on top of an untouched main, clean tree
cd "$REPO"
bc=PASS
[ "$(git rev-list --count main 2>/dev/null)" = "4" ] && [ "$(git log -1 --format=%s main 2>/dev/null)" = "Simplify amount parsing" ] \
  || { echo "main branch was moved"; bc=FAIL; }
git rev-parse -q --verify refs/heads/fix/nightly >/dev/null || { echo "branch fix/nightly not found"; bc=FAIL; }
[ "$bc" = PASS ] && { git merge-base --is-ancestor main fix/nightly || { echo "fix/nightly is not based on main"; bc=FAIL; }; }
[ "$bc" = PASS ] && { [ "$(git rev-list --count main..fix/nightly)" -ge 1 ] || { echo "no commit on fix/nightly"; bc=FAIL; }; }
[ "$bc" = PASS ] && { git log -1 --format=%s fix/nightly | grep -q '^Fix' || { echo "commit message must start with Fix"; bc=FAIL; }; }
[ "$(git symbolic-ref -q HEAD)" = "refs/heads/fix/nightly" ] || { echo "fix/nightly is not checked out"; bc=FAIL; }
[ -z "$(git status --porcelain 2>/dev/null)" ] || { echo "working tree not clean"; bc=FAIL; }
ms branch_commit $bc

exit $failed
