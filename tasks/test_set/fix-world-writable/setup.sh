python3 - <<'EOF'
import os
spec = {"site": 0o755, "site/index.html": 0o666, "site/app.js": 0o644, "site/uploads": 0o777,
        "site/uploads/a.png": 0o646, "site/uploads/b.png": 0o640, "site/bin": 0o755,
        "site/bin/deploy.sh": 0o757, "site/bin/run.sh": 0o750, "site/conf": 0o775, "site/conf/db.ini": 0o602}
for p, m in spec.items():
    if "." in os.path.basename(p):
        open(p, "w").write("x\n")
    else:
        os.makedirs(p, exist_ok=True)
for p, m in sorted(spec.items(), key=lambda kv: -len(kv[0])):
    os.chmod(p, m)
EOF
