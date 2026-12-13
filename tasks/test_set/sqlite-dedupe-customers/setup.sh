python3 - <<'EOF'
import random, sqlite3
rng = random.Random(2424)
c = sqlite3.connect("app.db")
c.execute("CREATE TABLE customers (id INTEGER PRIMARY KEY, email TEXT, name TEXT, created TEXT)")
c.execute("CREATE TABLE notes (id INTEGER PRIMARY KEY, body TEXT)")
c.execute("INSERT INTO notes VALUES (1, 'keep me')")
base = [f"{n}@example.com" for n in ["ann", "bob", "cy", "dee", "eve", "fox", "gil", "hal", "ivy", "jo"]]
for i in range(1, 41):
    e = rng.choice(base)
    e = rng.choice([e, e.upper(), " " + e, e.capitalize() + " "])
    c.execute("INSERT INTO customers VALUES (?, ?, ?, ?)", (i, e, f"Name {i}", f"2024-01-{i % 28 + 1:02d}"))
c.commit()
EOF
