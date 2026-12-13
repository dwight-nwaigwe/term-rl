[ "$(sha256sum < 'users.json' 2>/dev/null | cut -d" " -f1)" = "4678f76102ed16ecc0e13fa83fe7c3cc4d432ce2265210e41ea8bc1f97dc48c4" ] || { echo "users.json was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import json, sys
want = sorted(u["name"] for u in json.load(open("users.json")) if u.get("active") is True and u["age"] >= 30)
try:
    got = [l.strip() for l in open("active_30plus.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("active_30plus.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
