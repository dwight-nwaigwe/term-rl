python3 - <<'EOF'
import math
v = sorted(int(l.rsplit("latency_ms=", 1)[1]) for l in open("requests.log"))
open("percentiles.txt", "w").write("".join(f"p{p} {v[math.ceil(p / 100 * len(v)) - 1]}\n" for p in (50, 95, 99)))
EOF
