python3 - <<'EOF'
import random
rng = random.Random(3030)
rows = ["region\tquarter\tamount"]
for _ in range(90):
    r = rng.choice(["North", "South", "East", "West", "Central"])
    q = rng.choice(["Q1", "Q2", "Q3"] if r == "Central" else ["Q1", "Q2", "Q3", "Q4"])
    rows.append(f"{r}\t{q}\t{rng.randint(10, 5000)}")
open("sales.tsv", "w").write("\n".join(rows) + "\n")
EOF
