ALL="importer_runs schema_ok users_correct timestamps_utc report_correct"
failed=0
ms() { echo "MILESTONE $1 $2"; [ "$2" = PASS ] || failed=1; }
[ "$(sha256sum < 'userdb/db/schema.sql' 2>/dev/null | cut -d" " -f1)" = "145fb34d7ac8218eca2b1ea38860f9daa040aec8f18a8bb1211c614255bc75c6" ] || { echo "userdb/db/schema.sql was modified or removed"; exit 1; }
cd userdb 2>/dev/null || { echo "userdb/ missing"; for m in $ALL; do ms $m FAIL; done; exit 1; }
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp -a . "$W/p" && rm -f "$W/p/users.db" "$W/p/out/import_report.txt"
python3 -I - "$W/p" <<'EOF'
import os, sqlite3, subprocess, sys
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
w = sys.argv[1]
res = {}
def ms(name, ok, why=""):
    print(f"MILESTONE {name} {'PASS' if ok else 'FAIL'}")
    if not ok and why:
        print("  ", why)
    res[name] = ok
import json as _j
same_inputs = (_j.load(open("exports/users_2023.json")) == v1 and _j.load(open("exports/users_2024b.json"))["users"] == v3
               and [_j.loads(l) for l in open("exports/users_2024a.jsonl") if l.strip()] == v2)
r = subprocess.run(["python3", "import/import_users.py"], cwd=w, capture_output=True, text=True, timeout=120)
ok = same_inputs and r.returncode == 0 and os.path.exists(os.path.join(w, "users.db"))
ms("importer_runs", ok, f"importer failed in a fresh copy (or exports were modified): {r.stderr[-300:]}")
rows, schema_ok = [], False
if ok:
    c = sqlite3.connect(os.path.join(w, "users.db"))
    cols = [(x[1], x[2].upper(), x[3], x[5]) for x in c.execute("PRAGMA table_info(users)")]
    tables = [x[0] for x in c.execute("SELECT name FROM sqlite_master WHERE type='table'")]
    ref = sqlite3.connect(":memory:"); ref.executescript(open("db/schema.sql").read())
    want_cols = [(x[1], x[2].upper(), x[3], x[5]) for x in ref.execute("PRAGMA table_info(users)")]
    uniq = any(x[2] for x in c.execute("PRAGMA index_list(users)"))
    schema_ok = tables == ["users"] and cols == want_cols and uniq
    rows = sorted(c.execute("SELECT email, first_name, last_name, updated_at FROM users"))
ms("schema_ok", schema_ok, "users.db does not match db/schema.sql")
ms("users_correct", [r[:3] for r in rows] == [t[:3] for t in truth], f"{len(rows)} rows, expected {len(truth)} (or wrong names/emails)")
ms("timestamps_utc", bool(rows) and [r[3] for r in rows] == [t[3] for t in truth], "updated_at values are not the latest UTC timestamps")
try:
    rep = [" ".join(l.split()) for l in open(os.path.join(w, "out/import_report.txt")).read().splitlines() if l.strip()]
except OSError:
    rep = None
want = [f"v1 {len(v1)}", f"v2 {len(v2)}", f"v3 {len(v3)}", f"users {len(truth)}"]
here_ok = os.path.exists("users.db") and sorted(sqlite3.connect("users.db").execute("SELECT email, first_name, last_name, updated_at FROM users")) == truth
ms("report_correct", rep == want and here_ok, f"report {rep}, expected {want} (and users.db in userdb/ must be up to date)")
sys.exit(0 if all(res.values()) else 1)
EOF
