python3 - <<'EOF'
import io, random, tarfile
rng = random.Random(1515)
paths = ["etc/app/main.conf", "etc/app/logging.conf", "etc/nginx/site.conf", "srv/web/index.html",
         "srv/web/app.js", "etc/app/main.conf.bak", "docs/conf-guide.md", "opt/tool/tool.conf",
         "etc/old/legacy.CONF", "README"]
import gzip
with gzip.GzipFile("bundle.tar.gz", "wb", mtime=0) as gz, tarfile.open(fileobj=gz, mode="w") as t:
    for p in paths:
        data = f"# {p}\nvalue={rng.randint(1, 10**6)}\n".encode()
        ti = tarfile.TarInfo(p)
        ti.size, ti.mtime, ti.mode = len(data), 1700000000, 0o644
        t.addfile(ti, io.BytesIO(data))
EOF
