python3 - <<'EOF'
import os, random
rng = random.Random(909)
big = "shared_big.dat"
open(big, "wb").write(b"x" * 500000)
for d in ["images", "logs", "reports", "cache", "tmp"]:
    for i in range(rng.randint(2, 7)):
        sub = os.path.join("data", d, rng.choice(["", "a", "b/c"]))
        os.makedirs(sub, exist_ok=True)
        name = ("." if rng.random() < 0.2 else "") + f"f{i}.bin"
        open(os.path.join(sub, name), "wb").write(os.urandom(0) + bytes(rng.randint(1, 255) for _ in range(rng.randint(10, 9000))))
os.symlink(os.path.abspath(big), "data/logs/link_to_big")
os.symlink(os.path.abspath(big), "data/cache/a/also_big")
os.makedirs("data/empty", exist_ok=True)
EOF
