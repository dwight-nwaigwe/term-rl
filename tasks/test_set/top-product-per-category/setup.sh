python3 - <<'EOF'
import sqlite3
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
c = sqlite3.connect("store.db")
c.execute("CREATE TABLE products (id INTEGER PRIMARY KEY, name TEXT, category TEXT)")
c.execute("CREATE TABLE sales (id INTEGER PRIMARY KEY, product_id INTEGER, units INTEGER)")
c.executemany("INSERT INTO products VALUES (?, ?, ?)", products)
c.executemany("INSERT INTO sales VALUES (?, ?, ?)", sales)
c.commit()
EOF
