[ "$(sha256sum < 'requests.log' 2>/dev/null | cut -d" " -f1)" = "54fbba577641a8e3aeb6830af7317cf868461aac98131654378c660a0a4e11ed" ] || { echo "requests.log was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
from collections import defaultdict
ts = defaultdict(list)
for l in open("requests.log"):
    t, ip, _ = l.split()
    ts[ip].append(int(t))
want = []
for ip, v in ts.items():
    v.sort()
    if any(v[j] - v[i] <= 60 and j - i + 1 > 20 for i in range(len(v)) for j in range(i, len(v))):
        want.append(ip)
want.sort()
if "203.0.113.50" not in want or "203.0.113.51" in want:
    sys.exit("task data error")
try:
    got = [l.strip() for l in open("bursts.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("bursts.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
