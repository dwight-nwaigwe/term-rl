cat > rotate.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
dir=${1:?usage: rotate.sh DIR}
find "$dir" -maxdepth 1 -type f -regextype posix-extended -regex '.*/backup-[0-9]{4}-[0-9]{2}-[0-9]{2}\.tar\.gz' -printf '%f\n' \
  | sort -r | tail -n +6 | while read -r f; do rm -f -- "$dir/$f"; done
EOF
chmod +x rotate.sh && ./rotate.sh backups
