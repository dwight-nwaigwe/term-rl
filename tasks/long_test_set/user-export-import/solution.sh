cd userdb
python3 import/import_users.py || true
cat > import/import_users.py <<'PYEOF'
import glob, json, os, sqlite3
from datetime import datetime, timezone

def iso(dt):
    return dt.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

def load(path):
    if path.endswith(".jsonl"):
        for line in open(path):
            if line.strip():
                r = json.loads(line)
                yield "v2", r["email"], r["first"], r["last"], datetime.fromtimestamp(r["updated_at"], timezone.utc)
        return
    data = json.load(open(path))
    if isinstance(data, dict) and data.get("version") == 3:
        for r in data["users"]:
            yield "v3", r["contact"]["email"], r["profile"]["given"], r["profile"]["family"], datetime.fromisoformat(r["meta"]["updated"])
    else:
        for r in data:
            first, last = r["name"].split(" ", 1)
            yield "v1", r["mail"], first, last, datetime.strptime(r["updated"], "%Y-%m-%d").replace(tzinfo=timezone.utc)

def main():
    if os.path.exists("users.db"):
        os.remove("users.db")
    db = sqlite3.connect("users.db")
    db.executescript(open("db/schema.sql").read())
    counts, best = {"v1": 0, "v2": 0, "v3": 0}, {}
    for path in sorted(glob.glob("exports/*")):
        for ver, email, first, last, ts in load(path):
            counts[ver] += 1
            e = email.strip().lower()
            if e not in best or ts > best[e][2]:
                best[e] = (first, last, ts)
    for e in sorted(best):
        f, l, ts = best[e]
        db.execute("INSERT INTO users (email, first_name, last_name, updated_at) VALUES (?, ?, ?, ?)", (e, f, l, iso(ts)))
    db.commit()
    os.makedirs("out", exist_ok=True)
    open("out/import_report.txt", "w").write(f"v1 {counts['v1']}\nv2 {counts['v2']}\nv3 {counts['v3']}\nusers {len(best)}\n")

if __name__ == "__main__":
    main()
PYEOF
python3 import/import_users.py
