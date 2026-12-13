python3 - <<'EOF'
import random
rng = random.Random(3131)
seen = set()
rows = []
while len(rows) < 200:
    sku = f"SKU-{rng.randint(1, 40):03d}"
    ts = f"2024-0{rng.randint(1, 9)}-{rng.randint(1, 28):02d}T{rng.randint(0, 23):02d}:{rng.randint(0, 59):02d}:00Z"
    if (sku, ts) in seen:
        continue
    seen.add((sku, ts))
    rows.append(f"{sku},{rng.randint(0, 500)},{ts}")
open("updates.csv", "w").write("sku,qty,updated_at\n" + "\n".join(rows) + "\n")
EOF
