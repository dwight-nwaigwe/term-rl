python3 - <<'EOF'
import json, random
rng = random.Random(1919)
names = ["Acme, Inc.", "Bolt Ltd", 'The "Best" Shop', "Corner Store", "Delta & Sons"]
orders = []
for i in range(1, 31):
    items = [{"sku": f"S{rng.randint(100, 999)}", "qty": rng.randint(1, 5), "unit_price": rng.choice([0.1, 0.2, 1.05, 2.5, 9.99, 19.95, 3.33])}
             for _ in range(rng.randint(0 if i % 10 == 0 else 1, 5))]
    orders.append({"id": 1000 + i, "customer": {"name": rng.choice(names), "tier": rng.choice(["gold", "basic"])}, "items": items})
json.dump(orders, open("orders.json", "w"), indent=1)
EOF
