[ "$(sha256sum < 'events.json' 2>/dev/null | cut -d" " -f1)" = "5b3e428a0bb675306c4849ac1ea156b413d839bc9809580f0982136282e6f548" ] || { echo "events.json was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import json, sys
users = {}
for e in json.load(open("events.json")):
    if e.get("geo"):
        users.setdefault(e["geo"]["country"], set()).add(e["user"])
want = [f"{c} {len(u)}" for c, u in sorted(users.items(), key=lambda kv: (-len(kv[1]), kv[0]))]
try:
    got = [" ".join(l.split()) for l in open("country_users.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("country_users.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
