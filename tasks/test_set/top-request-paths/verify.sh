[ "$(sha256sum < 'logs/access.log' 2>/dev/null | cut -d" " -f1)" = "72d29961b2cf6404e70229618a0bcc88b04cc608e2daed6cec05b9490cebe608" ] || { echo "logs/access.log was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
from collections import Counter
c = Counter(line.split('"')[1].split()[1].split("?")[0] for line in open("logs/access.log"))
top = c.most_common(4)
assert top[2][1] != top[3][1], "task data has a tie"
want = [f"{n} {p}" for p, n in top[:3]]
try:
    got = [" ".join(l.split()) for l in open("top_paths.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("top_paths.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
