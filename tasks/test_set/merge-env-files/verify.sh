[ "$(sha256sum < 'defaults.env' 2>/dev/null | cut -d" " -f1)" = "8bc6e57f3411762e8d6396ae6235dd6dbf3079b1fce51db6e61a1218bf9a1050" ] || { echo "defaults.env was modified or removed"; exit 1; }
[ "$(sha256sum < 'override.env' 2>/dev/null | cut -d" " -f1)" = "56cbd08f046c4d3fefda361692d59ce513063a3a140f89d65d738364dcb53c8a" ] || { echo "override.env was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["APP_NAME=inventory", "APP_PORT=80", "CACHE_TTL=300", "DB_HOST=localhost", "DB_PORT=5432",
        "DB_URL=postgres://app@db.prod:5432/app?sslmode=require", "FEATURE_FLAGS=a=1,b=1,c=1",
        "LOG_LEVEL=warning", "SENTRY_DSN=https://key@sentry.example.com/12"]
try:
    got = [l.strip() for l in open("final.env").read().splitlines() if l.strip()]
except OSError:
    sys.exit("final.env missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
