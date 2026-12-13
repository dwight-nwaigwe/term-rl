python3 - <<'EOF'
import xml.etree.ElementTree as ET
from decimal import Decimal
rows = []
for b in ET.parse("catalog.xml").getroot().iter("book"):
    p = b.find("price")
    if p.get("currency", "USD") == "USD" and Decimal(p.text) > 30:
        rows.append((b.findtext("title"), p.text))
rows.sort(key=lambda r: (-Decimal(r[1]), r[0]))
open("expensive.txt", "w").write("".join(f"{t}|{p}\n" for t, p in rows))
EOF
