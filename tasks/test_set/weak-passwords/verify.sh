[ "$(sha256sum < 'users.txt' 2>/dev/null | cut -d" " -f1)" = "fc3b090aee18d018a1bee25e7d85a8bf6db96dba729c3e70e0ac266559cdad31" ] || { echo "users.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["bob", "carol", "frank", "grace", "ivan", "judy"]
try:
    got = [l.strip() for l in open("weak_users.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("weak_users.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
