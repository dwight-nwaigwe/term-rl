python3 - <<'EOF'
import random
rng = random.Random(2727)
ev = []
for ip_i in range(40):
    ip = f"198.51.100.{ip_i + 1}"
    n = rng.randint(5, 60)
    if ip_i % 9 == 0:
        start = rng.randint(0, 3000)
        ev += [(start + rng.randint(0, 60), ip) for _ in range(rng.choice([20, 21, 25]))]
    ev += [(rng.randint(0, 3600), ip) for _ in range(n)]
ev += [(1000 + i * 3, "203.0.113.50") for i in range(21)]
ev += [(2000 + i * 3, "203.0.113.51") for i in range(20)] + [(2061, "203.0.113.51")]
ev.sort()
open("requests.log", "w").write("".join(f"{1714500000 + t} {ip} /api/{rng.choice(['a', 'b'])}\n" for t, ip in ev))
EOF
