python3 -I - <<'EOF'
import os, stat, sys
spec = {"site": 0o755, "site/index.html": 0o666, "site/app.js": 0o644, "site/uploads": 0o777,
        "site/uploads/a.png": 0o646, "site/uploads/b.png": 0o640, "site/bin": 0o755,
        "site/bin/deploy.sh": 0o757, "site/bin/run.sh": 0o750, "site/conf": 0o775, "site/conf/db.ini": 0o602}
for p, m in spec.items():
    try:
        got = stat.S_IMODE(os.lstat(p).st_mode)
    except OSError:
        sys.exit(f"{p} missing")
    if got != m & ~0o002:
        sys.exit(f"{p} has mode {oct(got)}, expected {oct(m & ~0o002)}")
want = sorted(p for p, m in spec.items() if m & 0o002)
try:
    got = [l.strip() for l in open("fixed.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("fixed.txt missing")
if got != want:
    sys.exit(f"fixed.txt: expected {want}, got {got}")
EOF
