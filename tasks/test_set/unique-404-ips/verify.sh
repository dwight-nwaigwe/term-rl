[ "$(sha256sum < 'logs/access.log' 2>/dev/null | cut -d" " -f1)" = "ece604c845190ee95b285ace09a628b315ba9693ec6e7355bfedc319e7e15f1c" ] || { echo "logs/access.log was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import re, sys
ips = set()
for line in open("logs/access.log"):
    m = re.match(r'(\S+) .*?" (\d{3}) ', line)
    if m.group(2) == "404":
        ips.add(m.group(1))
try:
    got = open("unique_404_ips.txt").read().strip()
except OSError:
    sys.exit("unique_404_ips.txt missing")
if got != str(len(ips)):
    sys.exit(f"expected {len(ips)}, got {got!r}")
EOF
