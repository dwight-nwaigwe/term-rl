mkdir -p logs
python3 - <<'EOF'
import random
rng = random.Random(101)
ips = [f"10.0.{rng.randint(0, 9)}.{rng.randint(1, 254)}" for _ in range(80)]
paths = ["/", "/index.html", "/api/items", "/404.html", "/login", "/static/app.js", "/docs/404-guide"]
lines = []
for i in range(1500):
    ip = rng.choice(ips)
    st = rng.choices([200, 301, 404, 500], [80, 8, 7, 5])[0]
    size = rng.choice([404, 512, 1024, 2048, 4040])
    lines.append(f'{ip} - - [12/Mar/2024:{10 + i // 3600:02d}:{i // 60 % 60:02d}:{i % 60:02d} +0000] "GET {rng.choice(paths)} HTTP/1.1" {st} {size} "-" "curl/8.0"')
open("logs/access.log", "w").write("\n".join(lines) + "\n")
EOF
