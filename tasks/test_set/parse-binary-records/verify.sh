[ "$(sha256sum < 'readings.bin' 2>/dev/null | cut -d" " -f1)" = "68a2c817fe4b8b206ab19afea5e2441bddc6f0ec2c850b324620384406352cb1" ] || { echo "readings.bin was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
import random, struct
rng = random.Random(4141)
recs = []
for i in range(25):
    name = rng.choice(["temp", "pressure", "humidity", "wind", "rain"]) + f"_{i}"
    recs.append((rng.randint(1, 2**32 - 1), round(rng.uniform(-50, 1000), 3), name))
want = ["id,name,value"] + [f"{sid},{name[:8]},{val:.3f}" for sid, val, name in recs]
try:
    got = [l.strip() for l in open("readings.csv").read().splitlines() if l.strip()]
except OSError:
    sys.exit("readings.csv missing")
if got != want:
    bad = next((i for i, (a, b) in enumerate(zip(got, want)) if a != b), min(len(got), len(want)))
    sys.exit(f"line {bad + 1}: expected {want[bad] if bad < len(want) else None!r}, got {got[bad] if bad < len(got) else None!r}")
EOF
