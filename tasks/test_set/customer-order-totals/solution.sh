python3 - <<'EOF'
import csv
from decimal import Decimal
tot = {r["id"]: Decimal(0) for r in csv.DictReader(open("customers.csv"))}
names = {r["id"]: r["name"] for r in csv.DictReader(open("customers.csv"))}
for r in csv.DictReader(open("orders.csv")):
    tot[r["customer_id"]] += Decimal(r["amount"])
rows = sorted(((names[i], t) for i, t in tot.items()), key=lambda x: (-x[1], x[0]))
with open("customer_totals.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["name", "total"])
    for n, t in rows:
        w.writerow([n, f"{t:.2f}"])
EOF
