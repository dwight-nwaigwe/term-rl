[ "$(sha256sum < 'versions.txt' 2>/dev/null | cut -d" " -f1)" = "eb4da570626249a9eb34dea363a981de4b0b2c8f9003ce83a4ef93789e326aae" ] || { echo "versions.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["0.9.12", "1.0.0-alpha", "1.0.0-alpha.1", "1.0.0-alpha.10", "1.0.0-alpha.beta", "1.0.0-beta", "1.0.0-beta.2",
        "1.0.0-beta.11", "1.0.0-rc.1", "1.0.0", "1.2.0", "1.2.0+meta", "1.9.9", "1.10.0", "2.0.0-rc.1+build.7", "2.0.0"]
try:
    got = [l.strip() for l in open("sorted_versions.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("sorted_versions.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
