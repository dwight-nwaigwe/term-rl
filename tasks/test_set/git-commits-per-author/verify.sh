[ "$(git -C repo rev-list --count main 2>/dev/null)" = "24" ] || { echo "history of repo/ was changed"; exit 1; }
python3 -I - <<'EOF'
import subprocess, sys
from collections import Counter
c = Counter(subprocess.run(["git", "-C", "repo", "log", "--no-merges", "--format=%ae", "main"], capture_output=True, text=True).stdout.split())
want = [f"{n} {e}" for e, n in sorted(c.items(), key=lambda kv: (-kv[1], kv[0]))]
try:
    got = [" ".join(l.split()) for l in open("authors.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("authors.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
