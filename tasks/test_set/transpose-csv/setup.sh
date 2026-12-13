python3 - <<'EOF'
import csv, random
rng = random.Random(2828)
rows = [["metric", "Jan", "Feb", "Mar, Q1 end", "Apr"]]
for name in ["revenue", "cost, total", "users", 'note "x"', "churn"]:
    rows.append([name] + [str(rng.randint(1, 999)) for _ in range(4)])
with open("grid.csv", "w", newline="") as f:
    csv.writer(f).writerows(rows)
EOF
