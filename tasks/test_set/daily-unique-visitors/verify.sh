[ "$(sha256sum < 'access.log' 2>/dev/null | cut -d" " -f1)" = "12beb6483f0fcd12c5ae61e80d775989c029379c1309c400133ca88153bc59f4" ] || { echo "access.log was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
mon = {m: i for i, m in enumerate("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split(), 1)}
days = {}
for l in open("access.log"):
    d, m, rest = l.split("[", 1)[1].split("/", 2)
    days.setdefault(f"{rest[:4]}-{mon[m]:02d}-{d}", set()).add(l.split()[0])
want = [f"{d} {len(s)}" for d, s in sorted(days.items())]
try:
    got = [" ".join(l.split()) for l in open("daily_visitors.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("daily_visitors.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
