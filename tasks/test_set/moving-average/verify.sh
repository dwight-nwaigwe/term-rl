[ "$(sha256sum < 'prices.csv' 2>/dev/null | cut -d" " -f1)" = "c31cce75946eddd103d3cc94e2a1608a5a6e5f10c046f138fffed46595e60beb" ] || { echo "prices.csv was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
from decimal import Decimal
rows = [l.split(",") for l in open("prices.csv").read().splitlines()[1:]]
want = {}
for i in range(6, len(rows)):
    want[rows[i][0]] = sum(Decimal(r[1]) for r in rows[i - 6:i + 1]) / 7
try:
    got = [l.strip().split(",") for l in open("ma7.csv").read().splitlines() if l.strip()]
except OSError:
    sys.exit("ma7.csv missing")
if not got or got[0] != ["date", "ma7"]:
    sys.exit("wrong header")
if [g[0] for g in got[1:]] != list(want):
    sys.exit("wrong dates")
for d, v in got[1:]:
    if abs(Decimal(v) - want[d]) > Decimal("0.0005") or len(v.split(".")[-1]) != 3:
        sys.exit(f"{d}: got {v}, expected {want[d]:.3f}")
EOF
