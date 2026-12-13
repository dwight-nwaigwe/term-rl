[ "$(sha256sum < 'book.txt' 2>/dev/null | cut -d" " -f1)" = "d7975d59f2dac15802041f9e4ccf7f603e25f3c6dff6f861e9535658ee4e9aab" ] || { echo "book.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import re, sys
from collections import Counter
c = Counter(re.findall(r"[a-z]+", open("book.txt").read().lower()))
ranked = sorted(c.items(), key=lambda kv: (-kv[1], kv[0]))
want = [f"{w} {n}" for w, n in ranked[:10]]
try:
    got = [" ".join(l.split()) for l in open("top_words.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("top_words.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
