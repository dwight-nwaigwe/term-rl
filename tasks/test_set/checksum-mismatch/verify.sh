[ "$(sha256sum < 'downloads/SHA256SUMS' 2>/dev/null | cut -d" " -f1)" = "cf78391b038c7a9acdd38f5ac501d482fb40a1b680ec70731ccbb7098fab4221" ] || { echo "downloads/SHA256SUMS was modified or removed"; exit 1; }
[ "$(sha256sum < 'downloads/firmware.bin' 2>/dev/null | cut -d" " -f1)" = "11d6feb3efd2fe053b8a280bbb807e85c6ed487446eae56bca904444598b9241" ] || { echo "downloads/firmware.bin was modified or removed"; exit 1; }
[ "$(sha256sum < 'downloads/installer.sh' 2>/dev/null | cut -d" " -f1)" = "03f0b381b7f86b51a145df68bcf35c4db5d499ac9b0c30139c97e2fc63beffff" ] || { echo "downloads/installer.sh was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = sorted(["data set.csv", "firmware.bin", "installer.sh", "patch-2.diff"])
try:
    got = [l.strip() for l in open("bad_files.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("bad_files.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
