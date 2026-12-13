[ "$(sha256sum < 'ips.txt' 2>/dev/null | cut -d" " -f1)" = "09f3c98822c415e000a0321fbf7143ad0dd1493f2b53cf0e8c89c990be4ffb19" ] || { echo "ips.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import ipaddress, sys
n = ipaddress.ip_network("10.20.0.0/14")
want = [l.strip() for l in open("ips.txt") if ipaddress.ip_address(l.strip()) in n]
try:
    got = [l.strip() for l in open("inside.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("inside.txt missing")
if got != want:
    sys.exit(f"expected {len(want)} addresses, got {len(got)} (or wrong order)")
EOF
