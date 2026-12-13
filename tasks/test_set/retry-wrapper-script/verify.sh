[ -x retry.sh ] || { echo "retry.sh missing or not executable"; exit 1; }
python3 -I - <<'EOF'
import os, subprocess, sys, tempfile
d = tempfile.mkdtemp()
flaky = os.path.join(d, "flaky.sh")
open(flaky, "w").write('#!/bin/bash\nc=$(cat "$1" 2>/dev/null || echo 0); c=$((c + 1)); echo $c > "$1"\n[ $c -ge "$2" ] && exit 0\nexit $((40 + c))\n')
os.chmod(flaky, 0o755)
def run(n, need):
    cnt = os.path.join(d, f"count {n} {need}")
    r = subprocess.run(["./retry.sh", str(n), flaky, cnt, str(need)], capture_output=True, text=True, timeout=30)
    return r.returncode, int(open(cnt).read())
for n, need, rc_want, runs_want in [(3, 2, 0, 2), (3, 1, 0, 1), (2, 5, 42, 2), (4, 9, 44, 4)]:
    rc, runs = run(n, need)
    if (rc, runs) != (rc_want, runs_want):
        sys.exit(f"retry.sh {n} (command succeeds on attempt {need}): exit {rc} after {runs} runs, expected exit {rc_want} after {runs_want}")
r = subprocess.run(["./retry.sh", "1", "printf", "%s|", "a b", "c"], capture_output=True, text=True, timeout=10)
if r.stdout != "a b|c|":
    sys.exit(f"arguments not passed through exactly: {r.stdout!r}")
EOF
