python3 - <<'EOF'
import csv, json
from decimal import Decimal
with open("orders.csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["id", "customer", "total", "item_count"])
    for o in json.load(open("orders.json")):
        t = sum(Decimal(str(i["unit_price"])) * i["qty"] for i in o["items"])
        w.writerow([o["id"], o["customer"]["name"], f"{t:.2f}", sum(i["qty"] for i in o["items"])])
EOF
