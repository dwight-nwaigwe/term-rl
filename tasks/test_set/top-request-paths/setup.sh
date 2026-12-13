mkdir -p logs
python3 - <<'EOF'
import random
rng = random.Random(202)
weights = {"/index.html": 160, "/api/items": 140, "/login": 90, "/about": 60, "/static/app.css": 75}
reqs = [p for p, n in weights.items() for _ in range(n)]
reqs += [f"/search?q=term{rng.randint(1, 400)}&page={rng.randint(1, 3)}" for _ in range(150)]
reqs += [f"/api/items?id={rng.randint(1, 900)}" for _ in range(30)]
rng.shuffle(reqs)
lines = []
for i, p in enumerate(reqs):
    ip = f"192.168.{rng.randint(0, 3)}.{rng.randint(2, 250)}"
    lines.append(f'{ip} - - [02/Apr/2024:08:{i // 60 % 60:02d}:{i % 60:02d} +0000] "GET {p} HTTP/1.1" 200 {rng.randint(200, 9000)}')
open("logs/access.log", "w").write("\n".join(lines) + "\n")
EOF
