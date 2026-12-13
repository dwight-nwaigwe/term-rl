python3 -I - <<'EOF'
import os, random, sys, tarfile
rng = random.Random(1515)
paths = ["etc/app/main.conf", "etc/app/logging.conf", "etc/nginx/site.conf", "srv/web/index.html",
         "srv/web/app.js", "etc/app/main.conf.bak", "docs/conf-guide.md", "opt/tool/tool.conf",
         "etc/old/legacy.CONF", "README"]
allf = {p: f"# {p}\nvalue={rng.randint(1, 10**6)}\n".encode() for p in paths}
try:
    t = tarfile.open("bundle.tar.gz")
    if {m.name: t.extractfile(m).read() for m in t.getmembers() if m.isfile()} != allf:
        sys.exit("bundle.tar.gz was modified")
except (OSError, tarfile.TarError):
    sys.exit("bundle.tar.gz missing or unreadable")
want = {p: b for p, b in allf.items() if p.endswith(".conf")}
got = {}
for root, dirs, files in os.walk("conf"):
    for f in files:
        p = os.path.join(root, f)
        got[os.path.relpath(p, "conf")] = open(p, "rb").read()
if got != want:
    sys.exit(f"conf/ should contain exactly {sorted(want)}, found {sorted(got)} (or contents differ)")
EOF
