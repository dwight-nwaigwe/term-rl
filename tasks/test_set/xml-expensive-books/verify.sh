[ "$(sha256sum < 'catalog.xml' 2>/dev/null | cut -d" " -f1)" = "63acd9474f94d3006ccae63e3d30247b2e8443d93c09658b9da5a2ba874a4821" ] || { echo "catalog.xml was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys, xml.etree.ElementTree as ET
from decimal import Decimal
rows = [(b.findtext("title"), b.find("price").text) for b in ET.parse("catalog.xml").getroot().iter("book")
        if b.find("price").get("currency", "USD") == "USD" and Decimal(b.find("price").text) > 30]
want = [f"{t}|{p}" for t, p in sorted(rows, key=lambda r: (-Decimal(r[1]), r[0]))]
try:
    got = [l.strip() for l in open("expensive.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("expensive.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
