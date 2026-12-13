python3 - <<'EOF'
import random
rng = random.Random(606)
rows = []
for i in range(240):
    m = rng.choice([1, 2, 3, 5, 11])
    y = 2023 if m == 11 else 2024
    rows.append(f"{y}-{m:02d}-{rng.randint(1, 28):02d},{rng.choice(['login', 'logout', 'upload', 'delete'])},user{rng.randint(1, 30)}")
open("events.csv", "w").write("date,event,user\n" + "\n".join(rows) + "\n")
EOF
