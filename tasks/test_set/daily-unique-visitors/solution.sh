python3 - <<'EOF'
from datetime import datetime
days = {}
for l in open("access.log"):
    ts = l.split("[", 1)[1].split()[0]
    d = datetime.strptime(ts, "%d/%b/%Y:%H:%M:%S").date().isoformat()
    days.setdefault(d, set()).add(l.split()[0])
open("daily_visitors.txt", "w").write("".join(f"{d} {len(s)}\n" for d, s in sorted(days.items())))
EOF
