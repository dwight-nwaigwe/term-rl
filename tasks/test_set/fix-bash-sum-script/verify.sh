[ -x sum.sh ] || { echo "sum.sh missing or not executable"; exit 1; }
python3 -I - <<'EOF'
import os, subprocess, sys, tempfile
cases = ["1\n2\n3\n", "08\n09\n010\n", "-5\n 7 \n\n-08\n", "12\r\n30\r\n", "0\n", "4\n-4\n100", "007\n+3\n"]
for c in cases:
    fd, p = tempfile.mkstemp()
    with os.fdopen(fd, "w", newline="") as f:
        f.write(c)
    want = sum(int(x) for x in c.replace("\r", "").split("\n") if x.strip())
    r = subprocess.run(["./sum.sh", p], capture_output=True, text=True, timeout=10)
    os.remove(p)
    if r.stdout.strip() != str(want):
        sys.exit(f"sum.sh on {c!r} printed {r.stdout.strip()!r}, expected {want}")
EOF
