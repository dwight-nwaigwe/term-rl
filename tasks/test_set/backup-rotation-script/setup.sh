mkdir backups
python3 - <<'EOF'
import os, random
rng = random.Random(1414)
names = sorted({(f"backup-2024-{rng.choice([2, 3]):02d}-{d:02d}.tar.gz", 1700000000 + rng.randint(0, 10**6)) for d in rng.sample(range(1, 29), 12)})
names = list({n: t for n, t in names}.items())
for n, t in names:
    open("backups/" + n, "wb").write(b"x")
    os.utime("backups/" + n, (t, t))
open("backups/README", "w").write("do not delete\n")
open("backups/backup-notes.txt", "w").write("keep\n")
EOF
