python3 -I - <<'EOF'
import math, sys
v = sorted(int(l.rsplit("latency_ms=", 1)[1]) for l in open("requests.log"))
want = [f"p{p} {v[math.ceil(p * len(v) / 100) - 1]}" for p in (50, 95, 99)]
try:
    got = [" ".join(l.split()) for l in open("percentiles.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("percentiles.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
