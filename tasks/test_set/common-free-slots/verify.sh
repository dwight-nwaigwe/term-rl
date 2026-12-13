[ "$(sha256sum < 'busy.csv' 2>/dev/null | cut -d" " -f1)" = "1d2ff0defc3c965ce3877566247a6388e276c1224dbafa632a78cdd899cbd612" ] || { echo "busy.csv was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["10:20-11:00", "14:00-14:30", "15:45-16:50"]
try:
    got = [l.strip() for l in open("free_slots.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("free_slots.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
