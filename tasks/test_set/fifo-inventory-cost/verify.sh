[ "$(sha256sum < 'ledger.csv' 2>/dev/null | cut -d" " -f1)" = "3e86f8d4600520adf44e52428661882e42912f923bf6af7447e77c9489c6fb6e" ] || { echo "ledger.csv was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
from decimal import Decimal
units = []
cogs = Decimal(0)
for l in open("ledger.csv").read().splitlines()[1:]:
    d, t, q, c = l.split(",")
    if t == "buy":
        units += [Decimal(c)] * int(q)
    else:
        cogs += sum(units[:int(q)], Decimal(0)); units = units[int(q):]
want = [f"cogs {cogs:.2f}", f"remaining {sum(units, Decimal(0)):.2f}"]
try:
    got = [" ".join(l.split()) for l in open("fifo.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("fifo.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
