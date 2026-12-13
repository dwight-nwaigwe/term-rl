python3 - <<'EOF'
import sqlite3
import random
rng = random.Random(1717)
orders = []
for i in range(400):
    y = 2024 if rng.random() < 0.9 else 2023
    m = rng.choice([1, 2, 3, 4, 6, 7])
    ts = f"{y}-{m:02d}-{rng.randint(1, 28):02d} {rng.randint(0, 23):02d}:{rng.randint(0, 59):02d}:00"
    st = rng.choices(["paid", "shipped", "refunded"], [5, 4, 2])[0]
    orders.append((i + 1, ts, st, rng.randint(199, 50000)))
c = sqlite3.connect("shop.db")
c.execute("CREATE TABLE orders (id INTEGER PRIMARY KEY, created_at TEXT, status TEXT, amount_cents INTEGER)")
c.executemany("INSERT INTO orders VALUES (?, ?, ?, ?)", orders)
c.commit()
EOF
