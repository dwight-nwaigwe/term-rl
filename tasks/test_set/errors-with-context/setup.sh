python3 - <<'EOF'
import random
rng = random.Random(3535)
lines = []
for i in range(200):
    lvl = rng.choices(["INFO", "DEBUG", "WARN", "ERROR"], [60, 25, 10, 5])[0]
    lines.append(f"2024-07-01 10:{i // 60:02d}:{i % 60:02d} {lvl} worker-{rng.randint(1, 4)} step {i}")
lines[1] = lines[1].replace("INFO", "ERROR").replace("DEBUG", "ERROR").replace("WARN", "ERROR")
lines[50] = "2024-07-01 10:00:50 INFO message mentions error but lowercase"
open("app.log", "w").write("\n".join(lines) + "\n")
EOF
