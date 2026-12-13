python3 - <<'EOF'
import random
rng = random.Random(3939)
rows, stock = [], 0
for d in range(1, 29):
    if stock < 20 or rng.random() < 0.45:
        q = rng.randint(5, 40); stock += q
        rows.append(f"2024-02-{d:02d},buy,{q},{rng.randint(250, 900) / 100:.2f}")
    else:
        q = rng.randint(1, min(stock, 35)); stock -= q
        rows.append(f"2024-02-{d:02d},sell,{q},")
open("ledger.csv", "w").write("date,type,qty,unit_cost\n" + "\n".join(rows) + "\n")
EOF
