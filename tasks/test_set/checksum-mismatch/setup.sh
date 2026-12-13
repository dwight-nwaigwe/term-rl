mkdir -p downloads
python3 - <<'EOF'
import hashlib, random
rng = random.Random(1313)
names = ["release-1.0.tar.gz", "release-1.1.tar.gz", "notes v1.txt", "installer.sh", "data set.csv",
         "logo.png", "checksums-old.txt", "patch-2.diff", "firmware.bin", "readme.md"]
lines = []
for i, n in enumerate(names):
    data = bytes(rng.randint(0, 255) for _ in range(rng.randint(100, 3000)))
    h = hashlib.sha256(data).hexdigest()
    if n in ("installer.sh", "data set.csv", "firmware.bin"):
        data = data[:-1] + bytes([(data[-1] + 1) % 256])
    if n != "patch-2.diff":
        open(f"downloads/{n}", "wb").write(data)
    lines.append(f"{h} {'*' if i % 3 == 0 else ' '}{n}")
open("downloads/SHA256SUMS", "w").write("\n".join(lines) + "\n")
open("downloads/extra-unlisted.bin", "wb").write(b"junk")
EOF
