[ "$(sha256sum < 'sales.csv' 2>/dev/null | cut -d" " -f1)" = "9ab113fc58db2fa3f4d3f9d71caff515f6acd137943dd845eeccbe0ef0a28540" ] || { echo "sales.csv was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import csv, sys
from decimal import Decimal
t = sum(Decimal(r["amount"]) for r in csv.DictReader(open("sales.csv")) if r["region"] == "West")
try:
    got = open("west_total.txt").read().strip()
except OSError:
    sys.exit("west_total.txt missing")
if got != f"{t:.2f}":
    sys.exit(f"expected {t:.2f}, got {got!r}")
EOF
