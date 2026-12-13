sed -i 's#^SOURCE_DIR=.*#SOURCE_DIR=../app/data#; s#^EXCLUDES=.*#EXCLUDES=exclude.txt#' ops/backup.conf
printf 'data/cache\ncache\n*.tmp\n' > ops/exclude.txt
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
N=$(tar -tzf "$ARCHIVE" | grep -vc '/$')
# retention: keep the KEEP newest backups by the date in their names
ls "$DEST_DIR" | grep -E '^app-[0-9]{4}-[0-9]{2}-[0-9]{2}\.tar\.gz$' | sort -r | tail -n +$((KEEP + 1)) | while read -r f; do rm -f -- "$DEST_DIR/$f"; done
echo "$DATE ok $N" >> backup.log
EOF
cd /tmp && BACKUP_DATE=2024-06-30 bash "$OLDPWD/ops/backup.sh"
