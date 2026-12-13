python3 - <<'EOF'
import random
rng = random.Random(3838)
ev = []
for u in ["u1", "u2", "u3", "u4", "u5"]:
    t = 1717200000 + rng.randint(0, 3600)
    for i in range(rng.randint(15, 40)):
        t += rng.choice([30, 120, 600, 1700, 1800, 1801, 5000])
        ev.append((t, u))
ev.sort()
open("clicks.log", "w").write("".join(f"{t} {u}\n" for t, u in ev))
EOF
