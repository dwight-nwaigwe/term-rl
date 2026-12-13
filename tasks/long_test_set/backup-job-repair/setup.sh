mkdir -p ops backups
python3 - <<'EOF'
import os, random
rng = random.Random(6161)
files = {}
for p in ["data/db/main.sqlite", "data/uploads/a.png", "data/uploads/b.png", "data/uploads/2024/c.pdf",
          "data/config/app.json", "data/cache/thumbs/a_small.png", "data/cache/session.bin",
          "data/uploads/cache/user_cache_note.txt", "data/tmp_upload.tmp", "data/uploads/partial.tmp",
          "data/notes.tmpl", "data/.hidden_settings"]:
    files["app/" + p] = bytes(rng.randint(0, 255) for _ in range(rng.randint(50, 4000)))
def expected_members():
    out = []
    for p in files:
        rel = p[len("app/"):]
        parts = rel.split("/")
        if "cache" in parts[:-1] or rel.endswith(".tmp"):
            continue
        out.append(rel)
    return sorted(out)
for p, b in files.items():
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "wb").write(b)
for i, d in enumerate(["2024-06-18", "2024-06-25", "2024-06-19", "2024-06-21", "2024-06-29", "2024-06-20", "2024-06-27", "2024-06-24", "2024-06-26"]):
    p = f"backups/app-{d}.tar.gz"
    open(p, "wb").write(b"old backup")
    os.utime(p, (1719000000 - i * 5000,) * 2)
open("backups/README.txt", "w").write("Backups are kept for one week.\n")
open("backups/app-manual-export.tar.gz", "wb").write(b"manual")
EOF
cat > ops/backup.conf <<'EOF'
# Backup settings (paths relative to this file's directory)
SOURCE_DIR=/srv/app/data
DEST_DIR=../backups
EXCLUDES=excludes.txt
KEEP=7
EOF
printf 'cache\n.tmp\n' > ops/exclude.txt
cat > ops/backup.sh <<'EOF'
#!/bin/bash
# Nightly backup of the application data.
set -e
cd "$(dirname "$0")"
source ./backup.conf
DATE=${BACKUP_DATE:-$(date +%F)}
[ -d "$SOURCE_DIR" ] || { echo "source dir $SOURCE_DIR not found" >&2; exit 1; }
ARCHIVE="$DEST_DIR/app-$DATE.tar.gz"
tar -czf "$ARCHIVE" -C "$(dirname "$SOURCE_DIR")" --exclude-from="$EXCLUDES" "$(basename "$SOURCE_DIR")"
N=$(tar -tzf "$ARCHIVE" | wc -l)
# retention
ls -t "$DEST_DIR" | tail -n +$KEEP | while read f; do rm -f "$DEST_DIR/$f"; done
echo "$DATE ok $N" >> backup.log
EOF
cat > ops/NOTES.md <<'EOF'
# Ops notes

2024-06-01: The app no longer lives in /srv/app. It was moved into the same parent
directory as ops/ (the app/ directory), so the data directory is app/data.
2024-06-02: cron entry: 0 2 * * * BACKUP_DATE=$(date +\%F) bash /opt/ops/backup.sh
EOF
