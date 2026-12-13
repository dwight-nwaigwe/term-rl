[ "$(sha256sum < 'template.conf' 2>/dev/null | cut -d" " -f1)" = "1308d12ad64d8bb18ae946f99c8125b1c71dfa924ca455da3d37412fac8965fe" ] || { echo "template.conf was modified or removed"; exit 1; }
[ "$(sha256sum < 'values.env' 2>/dev/null | cut -d" " -f1)" = "c1b6d21a14c93740afc78930364cf6b53744b9a8e15842b3c1edb1c39f4d91a1" ] || { echo "values.env was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["name = orders", "listen = 0.0.0.0:8081", "db = postgres://db.internal:5432/orders", "log_level = info",
        "workers = 4", 'banner = "Hello, world"', "missing = []", "price = $5 and $PORT stay literal"]
try:
    got = [l.rstrip() for l in open("rendered.conf").read().splitlines() if l.strip()]
except OSError:
    sys.exit("rendered.conf missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
