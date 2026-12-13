mkdir -p logs
python3 - <<'EOF'
import random
rng = random.Random(1010)
real = ["alice", "bob", "carol", "deploy", "root"]
fake = ["admin", "oracle", "test", "ubuntu", "guest", "pi"]
lines = []
for i in range(500):
    t = f"Mar 14 {9 + i // 3600:02d}:{i // 60 % 60:02d}:{i % 60:02d}"
    pid = rng.randint(1000, 9999)
    ip = f"203.0.113.{rng.randint(1, 254)}"
    r = rng.random()
    if r < 0.35:
        msg = f"Accepted publickey for {rng.choice(real)} from {ip} port {rng.randint(1024, 65000)} ssh2"
    elif r < 0.6:
        msg = f"Failed password for {rng.choice(real)} from {ip} port {rng.randint(1024, 65000)} ssh2"
    elif r < 0.85:
        msg = f"Failed password for invalid user {rng.choice(fake)} from {ip} port {rng.randint(1024, 65000)} ssh2"
    else:
        msg = f"Connection closed by {ip} port {rng.randint(1024, 65000)} [preauth]"
    lines.append(f"{t} web01 sshd[{pid}]: {msg}")
lines.append("Mar 14 10:59:59 web01 sshd[1]: Failed password for nobody1 from 203.0.113.9 port 1 ssh2")
open("logs/auth.log", "w").write("\n".join(lines) + "\n")
EOF
