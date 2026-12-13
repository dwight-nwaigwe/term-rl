python3 -I - <<'EOF'
import sys
import os, random
rng = random.Random(1818)
blobs = [bytes(rng.randint(0, 255) for _ in range(rng.randint(500, 2000))) for _ in range(6)]
same_size = bytearray(blobs[0]); same_size[10] ^= 1
files = {
    "photos/2024/beach.jpg": blobs[0], "photos/backup/beach copy.jpg": blobs[0], "photos/misc/IMG_001.jpg": blobs[0],
    "photos/2024/dog.jpg": blobs[1], "photos/old/dog.jpg": blobs[1],
    "photos/2024/cat.jpg": blobs[2], "photos/2023/sunset.jpg": blobs[3], "photos/2023/sunset-edit.jpg": blobs[4],
    "photos/misc/almost_beach.jpg": bytes(same_size), "photos/misc/empty1.txt": b"", "photos/misc/notes.txt": blobs[5],
}
for p, b in files.items():
    try:
        if open(p, "rb").read() != b:
            sys.exit(f"{p} was modified")
    except OSError:
        sys.exit(f"{p} missing")
want = sorted(["photos/2024/beach.jpg\tphotos/backup/beach copy.jpg\tphotos/misc/IMG_001.jpg",
               "photos/2024/dog.jpg\tphotos/old/dog.jpg"])
try:
    got = [l.rstrip("\n\r") for l in open("dupes.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("dupes.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
