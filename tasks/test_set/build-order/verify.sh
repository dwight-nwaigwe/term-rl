[ "$(sha256sum < 'deps.txt' 2>/dev/null | cut -d" " -f1)" = "040368b875e41ef453bb4f1c6f7e2e50e9089a26a922274e4396cf3a69ebb55d" ] || { echo "deps.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["assets", "crypto", "logging", "cache", "db", "api", "auth", "cli", "i18n", "ui", "web"]
try:
    got = [l.strip() for l in open("build_order.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("build_order.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
