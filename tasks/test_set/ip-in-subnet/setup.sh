python3 - <<'EOF'
import random
rng = random.Random(2626)
out = []
for _ in range(300):
    out.append(f"10.{rng.choice([19, 20, 21, 22, 23, 24, 2, 200])}.{rng.randint(0, 255)}.{rng.randint(0, 255)}")
out += ["10.20.0.0", "10.23.255.255", "10.24.0.0", "110.20.1.1", "10.2.0.1"]
open("ips.txt", "w").write("\n".join(out) + "\n")
EOF
