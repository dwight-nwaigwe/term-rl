[ "$(sha256sum < 'grid.csv' 2>/dev/null | cut -d" " -f1)" = "6d29445d80048d53daff298f5fbf94af5d2c265f5d3c20887bdef338ad235e37" ] || { echo "grid.csv was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import csv, sys
rows = list(csv.reader(open("grid.csv", newline="")))
want = [list(r) for r in zip(*rows)]
try:
    got = [r for r in csv.reader(open("transposed.csv", newline="")) if r]
except OSError:
    sys.exit("transposed.csv missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
