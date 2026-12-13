python3 - <<'EOF'
import csv, random
rng = random.Random(2121)
names = ["Ada", "Grace", "Linus", "Ken", "Barbara", "Edsger", "Margaret", "Dennis", "Radia", "Frances"]
with open("customers.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["id", "name"])
    for i, n in enumerate(names, 1):
        w.writerow([i, n])
with open("orders.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["order_id", "customer_id", "amount"])
    for i in range(1, 61):
        w.writerow([500 + i, rng.choice([1, 2, 3, 4, 5, 6, 7, 2, 3]), f"{rng.randint(100, 20000) / 100:.2f}"])
    w.writerow([999, 4, "10.00"]); w.writerow([1000, 5, "0.10"]); w.writerow([1001, 5, "0.20"])
EOF
