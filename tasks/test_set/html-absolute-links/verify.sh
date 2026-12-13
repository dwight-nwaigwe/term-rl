[ "$(sha256sum < 'page.html' 2>/dev/null | cut -d" " -f1)" = "9560bb5b89216c1ffe1846a630564177d571542a3b4ded1f9bbb598a10bd51de" ] || { echo "page.html was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = sorted(["https://example.com/", "https://example.com/docs/api/index.html", "https://example.com/docs/guide/setup.html",
               "https://example.com/docs/guide/faq.html", "https://other.org/page?q=1&r=2", "https://example.com/docs/guide/intro.html",
               "https://cdn.example.net/lib.js"])
try:
    got = [l.strip() for l in open("links.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("links.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
