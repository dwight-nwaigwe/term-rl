[ "$(sha256sum < 'nginx.conf' 2>/dev/null | cut -d" " -f1)" = "cb7bdec4318cd5bd9c1ddaa646d91ea357f62acb9f381222ddaed3c2adac049e" ] || { echo "nginx.conf was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["10.0.1.10:9000", "10.0.1.11:9000", "api-spare.internal:9001", "10.0.1.14:9000"]
try:
    got = [l.strip() for l in open("api_servers.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("api_servers.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
