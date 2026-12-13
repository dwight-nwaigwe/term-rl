python3 -I - <<'EOF'
import hashlib, sys
import os, random
rng = random.Random(3434)
files = {}
for p in ["release/bin/tool", "release/lib/libcore.so", "release/README", "release/docs/user guide.txt",
          "release/docs/api/index.html", "release/.version", "release/share/data.bin"]:
    files[p] = bytes(rng.randint(0, 255) for _ in range(rng.randint(10, 3000)))
for p, b in files.items():
    if open(p, "rb").read() != b:
        sys.exit(f"{p} was modified")
want = [f"{hashlib.sha256(b).hexdigest()}  {p[len('release/'):]}" for p, b in sorted(files.items(), key=lambda kv: kv[0][len('release/'):])]
try:
    got = [l.rstrip("\n") for l in open("release/MANIFEST.sha256").read().splitlines() if l.strip()]
except OSError:
    sys.exit("release/MANIFEST.sha256 missing")
if [l.replace(" *", "  ") for l in got] != want:
    sys.exit(f"expected {want}, got {got}")
EOF
cd release && sha256sum -c --quiet MANIFEST.sha256 >/dev/null 2>&1 || { echo "sha256sum -c fails"; exit 1; }
