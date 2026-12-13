python3 - <<'EOF'
import random
rng = random.Random(2525)
titles = ["Dune", "Neuromancer", "Snow Crash", "Hyperion", "Foundation", "The Left Hand of Darkness",
          "Solaris", "Ubik", "Kindred", "Blindsight", "Annihilation", "Gideon & the Ninth"]
parts = ['<?xml version="1.0" encoding="UTF-8"?>', "<catalog>"]
for i, t in enumerate(titles):
    price = rng.choice(["12.50", "31.00", "45.99", "30.00", "30.01", "59.90", "45.99", "8.75"])
    cur = rng.choice(['', '', ' currency="USD"', ' currency="EUR"'])
    t = t.replace("&", "&amp;")
    parts.append(f'  <book id="b{i}">\n    <title>{t}</title>\n    <price{cur}>{price}</price>\n  </book>')
parts.append("  <!-- <book><title>Ghost</title><price>99.00</price></book> -->")
parts.append("</catalog>")
open("catalog.xml", "w").write("\n".join(parts) + "\n")
EOF
