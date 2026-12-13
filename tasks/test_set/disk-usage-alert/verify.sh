[ "$(sha256sum < 'df.txt' 2>/dev/null | cut -d" " -f1)" = "2af393418ae764fbbad520121cc2e2d35960b52bef7f85382a2d1a8c266fec85" ] || { echo "df.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["/mnt/nas share", "/", "/data", "/var/lib/docker", "/mnt/USB Backup"]
try:
    got = [l.strip() for l in open("full_mounts.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("full_mounts.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
