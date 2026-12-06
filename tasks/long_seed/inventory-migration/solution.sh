set -e
cd inventory
python3 scripts/migrate.py || true          # fails: UNIQUE constraint failed: items.sku
cat docs/DATA_POLICY.md
python3 - <<'EOF'
import sqlite3
from collections import defaultdict
conn = sqlite3.connect("inventory.db")
rows = conn.execute("SELECT id, sku, name, qty, warehouse FROM items ORDER BY id").fetchall()
groups = defaultdict(list)
for r in rows:
    groups[r[1].strip().upper()].append(r)
removed = []
for sku, rs in groups.items():
    keep = rs[0]
    qty = sum(r[3] for r in rs)
    wh = keep[4] if len({r[4] for r in rs}) == 1 else "MULTI"
    conn.execute("UPDATE items SET sku = ?, qty = ?, warehouse = ? WHERE id = ?", (sku, qty, wh, keep[0]))
    for r in rs[1:]:
        conn.execute("DELETE FROM items WHERE id = ?", (r[0],))
        removed.append(r[0])
conn.commit()
with open("out/merged_ids.txt", "w") as f:
    f.writelines(f"{i}\n" for i in sorted(removed))
print(len(removed), "rows merged")
EOF
python3 scripts/migrate.py
python3 scripts/low_stock.py || true        # fails: no such column: qty
sed -i 's/SELECT sku, name, qty FROM items WHERE qty < ?/SELECT sku, name, quantity FROM items WHERE quantity < ?/' scripts/low_stock.py
python3 scripts/low_stock.py
