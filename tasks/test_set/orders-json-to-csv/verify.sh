[ "$(sha256sum < 'orders.json' 2>/dev/null | cut -d" " -f1)" = "506b3dd498f358a6b53705bbb174814032d718f9543669a054388b3d3c17c977" ] || { echo "orders.json was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import csv, json, sys
from decimal import Decimal
want = [["id", "customer", "total", "item_count"]]
for o in json.load(open("orders.json")):
    t = sum(Decimal(str(i["unit_price"])) * i["qty"] for i in o["items"])
    want.append([str(o["id"]), o["customer"]["name"], f"{t:.2f}", str(sum(i["qty"] for i in o["items"]))])
try:
    got = [r for r in csv.reader(open("orders.csv", newline="")) if r]
except OSError:
    sys.exit("orders.csv missing")
if got != want:
    bad = next((i for i, (a, b) in enumerate(zip(got, want)) if a != b), min(len(got), len(want)))
    sys.exit(f"row {bad + 1} differs: expected {want[bad] if bad < len(want) else None}, got {got[bad] if bad < len(got) else None}")
EOF
