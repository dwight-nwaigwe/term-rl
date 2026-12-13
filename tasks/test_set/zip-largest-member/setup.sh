python3 - <<'EOF'
import random, zipfile
rng = random.Random(1616)
members = [("data/random1.bin", bytes(rng.randint(0, 255) for _ in range(60000))),
           ("data/random2.bin", bytes(rng.randint(0, 255) for _ in range(45000))),
           ("logs/zeros.log", b"0" * 250000), ("logs/app.log", ("line\n" * 20000).encode()), ("README.txt", b"readme")]
with zipfile.ZipFile("archive.zip", "w") as z:
    for name, data in members:
        z.writestr(zipfile.ZipInfo(name, date_time=(2024, 1, 1, 0, 0, 0)), data, compress_type=zipfile.ZIP_DEFLATED)
EOF
