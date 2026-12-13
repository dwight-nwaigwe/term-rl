python3 - <<'EOF'
from datetime import datetime
lines = [l for f in ("web1.log", "web2.log") for l in open(f)]
lines.sort(key=lambda l: datetime.fromisoformat(l.split()[0]))
open("merged.log", "w").writelines(lines)
EOF
