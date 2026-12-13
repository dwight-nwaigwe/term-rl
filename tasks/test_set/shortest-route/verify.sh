[ "$(sha256sum < 'roads.csv' 2>/dev/null | cut -d" " -f1)" = "8357f98218eac7a76a2203dc20d73fdd7ce4d484674c735aa275cee29ede7c24" ] || { echo "roads.csv was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["Ashford -> Carlow -> Fenwick -> Glenwood -> Hartley -> Kingsbridge", "total 31"]
try:
    got = [" ".join(l.split()) for l in open("route.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("route.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
