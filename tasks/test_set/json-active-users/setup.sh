python3 - <<'EOF'
import json, random
rng = random.Random(404)
names = ["Avery", "Blake", "Casey", "Devon", "Emery", "Finley", "Gray", "Harper", "Indy", "Jordan",
         "Kai", "Logan", "Morgan", "Noel", "Oakley", "Parker", "Quinn", "Reese", "Sage", "Taylor",
         "Umber", "Val", "Wren", "Xen", "Yael", "Zion"]
users = []
for i, n in enumerate(names):
    u = {"id": i + 1, "name": n, "age": rng.randint(18, 60)}
    r = rng.random()
    if r < 0.55:
        u["active"] = True
    elif r < 0.75:
        u["active"] = False
    elif r < 0.9:
        u["active"] = "true"
    if rng.random() < 0.3:
        u["email"] = f"{n.lower()}@example.com"
    users.append(u)
users[3].update(active="true", age=44)
users[7].update(active=True, age=30)
users[11].pop("active", None); users[11]["age"] = 52
json.dump(users, open("users.json", "w"), indent=2)
EOF
