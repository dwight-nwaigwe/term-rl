python3 - <<'EOF'
import random
rng = random.Random(1212)
pool = [f"{p}{i:02d}.example.net" for p in ["web", "db", "cache", "mq", "api"] for i in range(1, 13)]
old = rng.sample(pool, 35)
new = [h for h in old if rng.random() < 0.75] + rng.sample([h for h in pool if h not in old], 10)
def mess(hs, eol):
    out = []
    for h in hs:
        h2 = h.upper() if rng.random() < 0.15 else h
        out.append(h2 + (" " if rng.random() < 0.2 else ""))
        if rng.random() < 0.1:
            out.append(h)
    rng.shuffle(out)
    return eol.join(out) + eol
open("old_hosts.txt", "w", newline="").write(mess(old, "\n"))
open("new_hosts.txt", "w", newline="").write(mess(new, "\r\n"))
EOF
