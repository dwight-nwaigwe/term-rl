python3 -I - <<'EOF'
import sqlite3, sys
from collections import defaultdict
import random
rng = random.Random(1717)
orders = []
for i in range(400):
    y = 2024 if rng.random() < 0.9 else 2023
    m = rng.choice([1, 2, 3, 4, 6, 7])
    ts = f"{y}-{m:02d}-{rng.randint(1, 28):02d} {rng.randint(0, 23):02d}:{rng.randint(0, 59):02d}:00"
    st = rng.choices(["paid", "shipped", "refunded"], [5, 4, 2])[0]
    orders.append((i + 1, ts, st, rng.randint(199, 50000)))
try:
    if sorted(sqlite3.connect("file:shop.db?mode=ro", uri=True).execute("SELECT * FROM orders")) != orders:
        sys.exit("shop.db was modified")
except sqlite3.Error:
    sys.exit("shop.db missing or unreadable")
tot = defaultdict(int)
for _, ts, st, c in orders:
    if st != "refunded" and ts.startswith("2024-"):
        tot[ts[:7]] += c
want = ["month,revenue"] + [f"{m},{c // 100}.{c % 100:02d}" for m, c in sorted(tot.items())]
try:
    got = [l.strip() for l in open("revenue.csv").read().splitlines() if l.strip()]
except OSError:
    sys.exit("revenue.csv missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
