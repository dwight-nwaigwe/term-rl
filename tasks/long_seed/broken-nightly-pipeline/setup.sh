set -e
export GIT_AUTHOR_NAME="Dana Ops" GIT_AUTHOR_EMAIL="dana@example.com"
export GIT_COMMITTER_NAME="Dana Ops" GIT_COMMITTER_EMAIL="dana@example.com"
commit() { GIT_AUTHOR_DATE="$1" GIT_COMMITTER_DATE="$1" git commit -qm "$2"; }

mkdir pipeline && cd pipeline
git init -q -b main
git config user.name "Dana Ops"
git config user.email "dana@example.com"
mkdir -p data src tests

python3 - <<'EOF'
import csv, random
rng = random.Random(7)
regions = ["East", "North", "South", "West"]
with open("data/sales_raw.csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["date", "region", "amount"])
    for i in range(600):
        region = rng.choice(regions)
        if rng.random() < 0.12:  # sloppy upstream export: stray spaces around some region names
            region = rng.choice([region + " ", " " + region, region + "  "])
        cents = rng.randint(500, 250000)
        amount = f"{cents // 100:,}.{cents % 100:02d}"  # e.g. 1,234.50 for large amounts
        w.writerow([f"2024-05-{1 + i % 28:02d}", region, amount])
EOF

cat > .gitignore <<'EOF'
build/
out/
__pycache__/
EOF

cat > Makefile <<'EOF'
PY ?= python3

.PHONY: report test clean

report: out/report.csv

build/raw.csv: data/sales_raw.csv src/ingest.py
	mkdir -p build
	$(PY) src/ingest.py data/sales_raw.csv build/raw.csv

build/clean.csv: build/raw.csv src/clean.py
	$(PY) src/clean.py build/raw.csv build/clean.csv

out/report.csv: build/clean.csv src/aggregate.py
	mkdir -p out
	$(PY) src/aggregate.py build/clean.csv out/report.csv

test:
	$(PY) -m unittest discover -s tests -q

clean:
	rm -rf build out
EOF

cat > src/ingest.py <<'EOF'
"""Stage 1: copy the raw export into build/, normalising the header."""
import csv
import sys


def ingest(src, dst):
    with open(src, newline="") as fin, open(dst, "w", newline="") as fout:
        reader = csv.DictReader(fin)
        writer = csv.DictWriter(fout, fieldnames=["date", "region", "amount"])
        writer.writeheader()
        for row in reader:
            writer.writerow({k.strip().lower(): v for k, v in row.items()})


if __name__ == "__main__":
    ingest(sys.argv[1], sys.argv[2])
EOF

cat > src/clean.py <<'EOF'
"""Stage 2: drop malformed rows."""
import csv
import sys


def clean_rows(rows):
    for row in rows:
        if not row.get("region") or not row.get("amount"):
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

cat > src/aggregate.py <<'EOF'
"""Stage 3: total sales per region."""
import csv
import sys
from collections import defaultdict
from decimal import Decimal


def parse_amount(text):
    return Decimal(text.replace(",", ""))


def totals(rows):
    out = defaultdict(Decimal)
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

cat > tests/test_pipeline.py <<'EOF'
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from aggregate import totals  # noqa: E402
from clean import clean_rows  # noqa: E402


class TestClean(unittest.TestCase):
    def test_drops_rows_without_amount(self):
        rows = [{"region": "East", "amount": "1.00"}, {"region": "East", "amount": ""}]
        self.assertEqual(len(list(clean_rows(rows))), 1)

    def test_keeps_valid_rows(self):
        rows = [{"region": "North", "amount": "2.50"}, {"region": "South", "amount": "3.00"}]
        self.assertEqual(list(clean_rows(rows)), rows)


class TestAggregate(unittest.TestCase):
    def test_totals_per_region(self):
        rows = [{"region": "East", "amount": "1.25"}, {"region": "East", "amount": "2.00"},
                {"region": "West", "amount": "5.00"}]
        self.assertEqual({k: float(v) for k, v in totals(rows).items()}, {"East": 3.25, "West": 5.0})


if __name__ == "__main__":
    unittest.main()
EOF
git add -A && commit "2024-04-01T09:00:00+00:00" "Initial nightly report pipeline"

# Commit 2: "validation" that silently drops regions with stray whitespace (bug B, hidden: no crash).
python3 - <<'EOF'
p = "src/clean.py"
s = open(p).read()
s = s.replace('''"""Stage 2: drop malformed rows."""
import csv
import sys
''', '''"""Stage 2: drop malformed rows and unknown regions."""
import csv
import sys

REGIONS = {"East", "North", "South", "West"}
''')
s = s.replace('''        if not row.get("region") or not row.get("amount"):
            continue
        yield row''', '''        if not row.get("region") or not row.get("amount"):
            continue
        if row["region"] not in REGIONS:
            continue
        yield row''')
open(p, "w").write(s)
EOF
git add -A && commit "2024-04-20T14:30:00+00:00" "Validate regions in clean step"

# Commit 3: rename stage 1 without updating the Makefile (bug A: make fails immediately).
git mv src/ingest.py src/load.py
sed -i 's/Stage 1: copy/Stage 1: load/' src/load.py
git add -A && commit "2024-05-02T10:15:00+00:00" "Rename ingest stage to load"

# Commit 4: "simplify" amount parsing; breaks on thousands separators (bug C: crash, only reached after A is fixed).
python3 - <<'EOF'
p = "src/aggregate.py"
s = open(p).read()
s = s.replace('''from collections import defaultdict
from decimal import Decimal


def parse_amount(text):
    return Decimal(text.replace(",", ""))


def totals(rows):
    out = defaultdict(Decimal)''', '''from collections import defaultdict


def parse_amount(text):
    return float(text)


def totals(rows):
    out = defaultdict(float)''')
open(p, "w").write(s)
EOF
git add -A && commit "2024-05-03T16:45:00+00:00" "Simplify amount parsing"
