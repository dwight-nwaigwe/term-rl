python3 - <<'EOF'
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
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "wb").write(b)
EOF
