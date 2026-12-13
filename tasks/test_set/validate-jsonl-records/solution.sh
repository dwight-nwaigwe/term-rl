python3 - <<'EOF'
import json
def isint(v):
    return isinstance(v, int) and not isinstance(v, bool)
out = []
for n, line in enumerate(open("records.jsonl"), 1):
    try:
        r = json.loads(line)
    except ValueError:
        r = None
    if not isinstance(r, dict):
        out.append(f"line:{n}"); continue
    e = r.get("email")
    ok = (isint(r.get("id")) and isinstance(e, str) and e.count("@") == 1 and all(e.split("@"))
          and isint(r.get("age")) and 0 <= r["age"] <= 150
          and isinstance(r.get("tags"), list) and all(isinstance(t, str) for t in r["tags"]))
    if not ok:
        out.append(f"id:{r['id']}" if isint(r.get("id")) else f"line:{n}")
open("invalid.txt", "w").write("\n".join(out) + "\n")
EOF
