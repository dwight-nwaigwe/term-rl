[ "$(sha256sum < 'app.log' 2>/dev/null | cut -d" " -f1)" = "d00478387fc09464b4beeda2e0eb751cbaa74a3de8ca84394c810d7a31e58788" ] || { echo "app.log was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
lines = open("app.log").read().splitlines()
keep = sorted({j for i, l in enumerate(lines) if l.split()[2] == "ERROR" for j in range(max(0, i - 2), min(len(lines), i + 3))})
want = []
for k, j in enumerate(keep):
    if k and j != keep[k - 1] + 1:
        want.append("--")
    want.append(lines[j])
try:
    got = [l.rstrip("\n") for l in open("errors.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("errors.txt missing")
if got != want:
    sys.exit(f"expected {len(want)} lines, got {len(got)} (or different content)")
EOF
