mkdir -p userdb/exports userdb/db userdb/docs userdb/import userdb/out
cd userdb
python3 - <<'EOF'
import json, random
from datetime import datetime, timedelta, timezone
rng = random.Random(6262)
firsts = ["Ann", "Ben", "Cara", "Dev", "Eli", "Fay", "Gus", "Hiro", "Ines", "Jon", "Kemi", "Lars", "Mia", "Nico", "Ola", "Pia"]
lasts = ["Lee", "Okafor", "van Dijk", "Silva", "Novak", "Ito", "Brown", "de la Cruz"]
people = []
for i in range(40):
    f, l = rng.choice(firsts), rng.choice(lasts)
    people.append((f, l, f"{f.lower()}.{l.lower().replace(' ', '')}{i}@example.org"))
recs = []
def stamp():
    return datetime(2023, 1, 1, tzinfo=timezone.utc) + timedelta(seconds=rng.randint(0, 3 * 10**7))
v1, v2, v3 = [], [], []
for f, l, e in people:
    for _ in range(rng.choice([1, 1, 1, 2, 3])):
        ver = rng.choice([1, 2, 3])
        f2 = f if rng.random() < 0.8 else f + "ie"
        mail = rng.choice([e, e.upper(), " " + e, e.capitalize()])
        t = stamp()
        if ver == 1:
            t = t.replace(hour=0, minute=0, second=0)
            v1.append({"name": f"{f2} {l}", "mail": mail, "updated": t.strftime("%Y-%m-%d")})
        elif ver == 2:
            v2.append({"first": f2, "last": l, "email": mail, "updated_at": int(t.timestamp())})
        else:
            off = timedelta(hours=rng.choice([-7, 0, 2, 5]))
            v3.append({"profile": {"given": f2, "family": l}, "contact": {"email": mail},
                       "meta": {"updated": t.astimezone(timezone(off)).isoformat()}})
        recs.append((t, f2, l, e))
best = {}
for t, f2, l, e in recs:
    if e not in best or t > best[e][0]:
        best[e] = (t, f2, l)
truth = sorted((e, f2, l, t.strftime("%Y-%m-%dT%H:%M:%SZ")) for e, (t, f2, l) in best.items())
json.dump(v1, open("exports/users_2023.json", "w"), indent=1)
open("exports/users_2024a.jsonl", "w").write("".join(json.dumps(r) + "\n" for r in v2))
json.dump({"version": 3, "exported_by": "crm", "users": v3}, open("exports/users_2024b.json", "w"), indent=1)
EOF
cat > db/schema.sql <<'EOF'
CREATE TABLE users (
    id INTEGER PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    updated_at TEXT NOT NULL
);
EOF
cat > docs/FORMATS.md <<'EOF'
# Export formats

v1 (users_2023.json): a JSON array of {"name", "mail", "updated"}. name is
"FIRST LAST" where FIRST is the first word and LAST is everything after it. updated is
a date (YYYY-MM-DD), meaning midnight UTC.

v2 (*.jsonl): one JSON object per line: {"first", "last", "email", "updated_at"} with
updated_at in Unix seconds.

v3 (users_2024b.json): {"version": 3, "users": [...]} where each user is
{"profile": {"given", "family"}, "contact": {"email"}, "meta": {"updated"}} and
updated is an ISO 8601 timestamp with a UTC offset.
EOF
cat > import/import_users.py <<'PYEOF'
"""Import user exports into users.db. Usage: python3 import/import_users.py (from the project root)."""
import glob
import json
import os
import sqlite3


def load_v1(path):
    for r in json.load(open(path)):
        first, last = r["name"].split(" ", 1)
        yield {"email": r["mail"], "first": first, "last": last, "updated": r["updated"]}


def load_v2(path):
    for line in open(path):
        r = json.loads(line)
        yield {"email": r["email"], "first": r["first"], "last": r["last"], "updated": str(r["updated_at"])}


def main():
    if os.path.exists("users.db"):
        os.remove("users.db")
    db = sqlite3.connect("users.db")
    db.executescript(open("db/schema.sql").read())
    rows = []
    for path in sorted(glob.glob("exports/*")):
        if path.endswith(".jsonl"):
            rows += load_v2(path)
        else:
            rows += load_v1(path)
    for r in rows:
        db.execute("INSERT OR REPLACE INTO users (email, first_name, last_name, updated_at) VALUES (?, ?, ?, ?)",
                   (r["email"], r["first"], r["last"], r["updated"]))
    db.commit()


if __name__ == "__main__":
    main()
PYEOF
