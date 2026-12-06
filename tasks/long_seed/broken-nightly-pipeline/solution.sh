set -e
cd pipeline
make report 2>&1 | tail -3 || true          # fails: src/ingest.py is gone
git log --oneline --stat | head -30
sed -i 's#src/ingest.py#src/load.py#g' Makefile
make report 2>&1 | tail -3 || true          # now crashes on "1,234.50"
python3 - <<'EOF'
p = "src/aggregate.py"
s = open(p).read()
s = s.replace("return float(text)", 'return float(text.replace(",", ""))')
open(p, "w").write(s)
EOF
make report
# Totals are still too low: compare row counts between stages.
wc -l data/sales_raw.csv build/raw.csv build/clean.csv
python3 - <<'EOF'
p = "src/clean.py"
s = open(p).read()
s = s.replace('''        if row["region"] not in REGIONS:''', '''        row = {**row, "region": row["region"].strip()}
        if row["region"] not in REGIONS:''')
open(p, "w").write(s)
EOF
make clean report
cat > tests/test_regression.py <<'EOF'
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from aggregate import parse_amount  # noqa: E402
from clean import clean_rows  # noqa: E402


class TestRegressions(unittest.TestCase):
    def test_region_whitespace_is_kept(self):
        rows = [{"region": "West ", "amount": "1.00"}, {"region": " East", "amount": "2.00"}]
        self.assertEqual([r["region"] for r in clean_rows(rows)], ["West", "East"])

    def test_thousands_separator(self):
        self.assertAlmostEqual(parse_amount("1,234.50"), 1234.50)


if __name__ == "__main__":
    unittest.main()
EOF
make test
git checkout -q -b fix/nightly
git add -A
git commit -qm "Fix nightly report: Makefile path, amount parsing, region whitespace"
git status --short
