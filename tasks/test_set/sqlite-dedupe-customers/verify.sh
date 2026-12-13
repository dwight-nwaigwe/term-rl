python3 -I - <<'EOF'
import random, sqlite3, sys
rng = random.Random(2424)
base = [f"{n}@example.com" for n in ["ann", "bob", "cy", "dee", "eve", "fox", "gil", "hal", "ivy", "jo"]]
want = {}
for i in range(1, 41):
    e = rng.choice(base)
    e = rng.choice([e, e.upper(), " " + e, e.capitalize() + " "])
    k = e.strip().lower()
    if k not in want.values():
        want[i] = k
want_rows = [(i, e, f"Name {i}", f"2024-01-{i % 28 + 1:02d}") for i, e in sorted(want.items())]
try:
    c = sqlite3.connect("file:app.db?mode=ro", uri=True)
    got = c.execute("SELECT id, email, name, created FROM customers ORDER BY id").fetchall()
    notes = c.execute("SELECT * FROM notes").fetchall()
except sqlite3.Error as e:
    sys.exit(f"cannot read app.db: {e}")
if got != want_rows:
    sys.exit(f"customers table is not as expected: got {len(got)} rows, expected {len(want_rows)}")
if notes != [(1, "keep me")]:
    sys.exit("notes table changed")
EOF
