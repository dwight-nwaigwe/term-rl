[ "$(sha256sum < 'old.json' 2>/dev/null | cut -d" " -f1)" = "3e15455958705a2b037e5b63ab2752fbb385096594f023b434847bf5aa99bc41" ] || { echo "old.json was modified or removed"; exit 1; }
[ "$(sha256sum < 'new.json' 2>/dev/null | cut -d" " -f1)" = "7f1494c232c03aabc2994f6270382581dd7050276b7762d475ebd5963dbbecb1" ] || { echo "new.json was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["+ cache", "- db.pool", "~ features", "~ server.port", "+ server.tls.cert", "~ server.tls.enabled"]
try:
    got = [" ".join(l.split()) for l in open("diff.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("diff.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
