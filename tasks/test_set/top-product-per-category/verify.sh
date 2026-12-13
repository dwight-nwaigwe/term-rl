python3 -I - <<'EOF'
import sqlite3, sys
import random
rng = random.Random(3737)
cats = ["books", "garden", "kitchen", "toys", "music"]
products = [(i, f"Product {chr(64 + i % 26 + 1)}{i}", cats[i % 5]) for i in range(1, 31)]
sales = []
for _ in range(300):
    pid = rng.randint(1, 30)
    if pid % 5 != 4:
        sales.append((len(sales) + 1, pid, rng.randint(1, 9)))
sales.append((len(sales) + 1, 5, 0))
try:
    c = sqlite3.connect("file:store.db?mode=ro", uri=True)
    same = sorted(c.execute("SELECT * FROM products")) == products and sorted(c.execute("SELECT * FROM sales")) == sales
except sqlite3.Error:
    same = False
if not same:
    sys.exit("store.db was modified")
prods = {i: (n, cat) for i, n, cat in products}
units = {}
for _, pid, u in sales:
    units[pid] = units.get(pid, 0) + u
best = {}
for pid in sorted(units):
    n, cat = prods[pid]
    if cat not in best or units[pid] > units[best[cat]]:
        best[cat] = pid
want = [f"{cat}|{prods[pid][0]}" for cat, pid in sorted(best.items())]
try:
    got = [l.strip() for l in open("top_products.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("top_products.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
