python3 - <<'EOF'
import random
rng = random.Random(2020)
lines = []
for i in range(1200):
    lat = int(rng.lognormvariate(4, 0.8))
    lines.append(f"2024-05-01T12:{i // 60 % 60:02d}:{i % 60:02d}Z GET /api/v{rng.randint(1, 2)}/x status=200 latency_ms={lat}")
open("requests.log", "w").write("\n".join(lines) + "\n")
EOF
