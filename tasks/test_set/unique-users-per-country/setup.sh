python3 - <<'EOF'
import json, random
rng = random.Random(2222)
countries = ["DE", "US", "BR", "JP", "IN", "FR", "NG"]
ev = []
for i in range(700):
    e = {"id": i, "user": f"u{rng.randint(1, 120)}", "type": rng.choice(["view", "click", "buy"])}
    if rng.random() < 0.9:
        e["geo"] = {"country": rng.choices(countries, [9, 8, 5, 4, 4, 2, 3])[0], "city": "x"}
    ev.append(e)
json.dump(ev, open("events.json", "w"))
EOF
