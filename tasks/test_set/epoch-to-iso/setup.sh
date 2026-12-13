python3 - <<'EOF'
import random
rng = random.Random(1111)
lines = []
for i in range(120):
    t = rng.randint(1690000000, 1720000000)
    ts = str(t * 1000 + rng.randint(0, 999)) if rng.random() < 0.3 else str(t)
    lines.append(f"{ts}|{rng.choice(['start', 'stop', 'backup ok', 'disk full', 'deploy v1.2'])}")
open("events.log", "w").write("\n".join(lines) + "\n")
EOF
