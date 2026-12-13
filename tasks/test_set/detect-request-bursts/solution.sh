python3 - <<'EOF'
from collections import defaultdict
ts = defaultdict(list)
for l in open("requests.log"):
    t, ip, _ = l.split()
    ts[ip].append(int(t))
out = []
for ip, v in ts.items():
    v.sort()
    if any(v[i + 20] - v[i] <= 60 for i in range(len(v) - 20)):
        out.append(ip)
open("bursts.txt", "w").write("".join(ip + "\n" for ip in sorted(out)))
EOF
