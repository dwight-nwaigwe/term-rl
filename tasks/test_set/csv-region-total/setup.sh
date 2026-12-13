python3 - <<'EOF'
import csv, random
rng = random.Random(303)
first = ["Ana", "Ben", "Chen", "Dara", "Eli", "Fay", "Gus", "Hana"]
last = ["Smith", "Ng", "Okafor", "Lopez", "Kim", "Brown"]
regions = ["West", "East", "Westfield", "North", "West", "South"]
with open("sales.csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["id", "customer", "region", "amount"])
    for i in range(1, 401):
        name = f"{rng.choice(last)}, {rng.choice(first)}" if rng.random() < 0.5 else f"{rng.choice(first)} {rng.choice(last)}"
        w.writerow([i, name, rng.choice(regions), f"{rng.randint(100, 99999) / 100:.2f}"])
EOF
