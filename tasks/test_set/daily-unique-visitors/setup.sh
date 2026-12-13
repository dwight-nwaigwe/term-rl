python3 - <<'EOF'
import random
rng = random.Random(3636)
days = [("28", "Feb"), ("29", "Feb"), ("01", "Mar"), ("02", "Mar"), ("10", "Mar"), ("01", "Apr")]
lines = []
for d, m in days:
    for i in range(rng.randint(40, 120)):
        ip = f"172.16.{rng.randint(0, 2)}.{rng.randint(1, 40)}"
        lines.append(f'{ip} - - [{d}/{m}/2024:{rng.randint(0, 23):02d}:{rng.randint(0, 59):02d}:{rng.randint(0, 59):02d} +0000] "GET / HTTP/1.1" 200 {rng.randint(100, 999)}')
open("access.log", "w").write("\n".join(lines) + "\n")
EOF
