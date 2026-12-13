[ "$(sha256sum < 'customers.csv' 2>/dev/null | cut -d" " -f1)" = "d513dcdf85612d4ac47781329abf97d7b21b492632fb6b693cff10697932eee0" ] || { echo "customers.csv was modified or removed"; exit 1; }
[ "$(sha256sum < 'orders.csv' 2>/dev/null | cut -d" " -f1)" = "a3b7d963a5000d87c352ab8b26f8f1dcc1fb6c006c1408298d30c8905d2d3a29" ] || { echo "orders.csv was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import csv, sys
from decimal import Decimal
names = {r["id"]: r["name"] for r in csv.DictReader(open("customers.csv"))}
tot = {i: Decimal(0) for i in names}
for r in csv.DictReader(open("orders.csv")):
    tot[r["customer_id"]] += Decimal(r["amount"])
want = [["name", "total"]] + [[n, f"{t:.2f}"] for n, t in sorted(((names[i], t) for i, t in tot.items()), key=lambda x: (-x[1], x[0]))]
try:
    got = [[c.strip() for c in r] for r in csv.reader(open("customer_totals.csv", newline="")) if r]
except OSError:
    sys.exit("customer_totals.csv missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
