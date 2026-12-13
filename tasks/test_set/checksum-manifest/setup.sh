python3 - <<'EOF'
import os, random
rng = random.Random(3434)
files = {}
for p in ["release/bin/tool", "release/lib/libcore.so", "release/README", "release/docs/user guide.txt",
          "release/docs/api/index.html", "release/.version", "release/share/data.bin"]:
    files[p] = bytes(rng.randint(0, 255) for _ in range(rng.randint(10, 3000)))
for p, b in files.items():
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "wb").write(b)
EOF
