python3 - <<'EOF'
import sqlite3
rows = sqlite3.connect("shop.db").execute(
    "SELECT substr(created_at, 1, 7) m, SUM(amount_cents) FROM orders "
    "WHERE status != 'refunded' AND created_at LIKE '2024-%' GROUP BY m ORDER BY m").fetchall()
with open("revenue.csv", "w") as f:
    f.write("month,revenue\n")
    for m, c in rows:
        f.write(f"{m},{c // 100}.{c % 100:02d}\n")
EOF
