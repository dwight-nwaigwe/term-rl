python3 - <<'EOF'
import sqlite3
c = sqlite3.connect("store.db")
rows = c.execute('''
    SELECT p.category, p.name, p.id, SUM(s.units) AS u FROM products p JOIN sales s ON s.product_id = p.id
    GROUP BY p.id ORDER BY p.category, u DESC, p.id''').fetchall()
out, seen = [], set()
for cat, name, pid, u in rows:
    if cat not in seen:
        seen.add(cat); out.append(f"{cat}|{name}")
open("top_products.txt", "w").write("\n".join(out) + "\n")
EOF
