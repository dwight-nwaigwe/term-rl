python3 - <<'EOF'
from html.parser import HTMLParser
from urllib.parse import urljoin, urldefrag
base = "https://example.com/docs/guide/intro.html"
out = set()
class P(HTMLParser):
    def handle_starttag(self, tag, attrs):
        h = dict(attrs).get("href")
        if tag == "a" and h is not None and not h.lower().startswith(("mailto:", "javascript:")):
            out.add(urldefrag(urljoin(base, h))[0])
P().feed(open("page.html").read())
open("links.txt", "w").write("".join(u + "\n" for u in sorted(out)))
EOF
