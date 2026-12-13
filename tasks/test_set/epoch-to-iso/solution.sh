python3 - <<'EOF'
from datetime import datetime, timezone
out = []
for line in open("events.log"):
    ts, ev = line.rstrip("\n").split("|", 1)
    t = int(ts) // 1000 if len(ts) == 13 else int(ts)
    out.append(datetime.fromtimestamp(t, timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ") + "|" + ev)
open("events_iso.log", "w").write("\n".join(out) + "\n")
EOF
