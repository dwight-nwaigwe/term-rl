python3 - <<'EOF'
import random, struct
rng = random.Random(4141)
recs = []
for i in range(25):
    name = rng.choice(["temp", "pressure", "humidity", "wind", "rain"]) + f"_{i}"
    recs.append((rng.randint(1, 2**32 - 1), round(rng.uniform(-50, 1000), 3), name))
data = b"RDG1" + struct.pack("<HH", 1, len(recs))
for sid, val, name in recs:
    data += struct.pack("<Id8s", sid, val, name.encode()[:8])
open("readings.bin", "wb").write(data)
EOF
