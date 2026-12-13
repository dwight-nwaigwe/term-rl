[ "$(sha256sum < 'settings.ini' 2>/dev/null | cut -d" " -f1)" = "1c7251513b89480c37e8e3f9f313e3f6f1671ed410f575bfb999202be2ae7524" ] || { echo "settings.ini was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import json, sys
want = {
    "server": {"Host": "0.0.0.0", "Port": "8443", "MaxConnections": "512", "tlsCert": "/etc/ssl/server.pem"},
    "database": {"URL": "postgres://db:5432/main", "PoolSize": "20", "timeout_ms": "1500"},
    "Logging": {"Level": "INFO", "Format": "%%(asctime)s %%(message)s"},
}
alt = json.loads(json.dumps(want).replace("%%", "%"))
try:
    got = json.load(open("settings.json"))
except (OSError, ValueError) as e:
    sys.exit(f"settings.json missing or invalid: {e}")
if got != want and got != alt:
    sys.exit(f"expected {want}, got {got}")
EOF
