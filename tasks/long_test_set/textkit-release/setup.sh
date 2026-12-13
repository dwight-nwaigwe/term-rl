mkdir textkit && cd textkit
git init -q -b main
git config user.name "Maintainer" && git config user.email "maint@example.com"
mkdir -p textkit tests docs
cat > textkit/__init__.py <<'PYEOF'
"""textkit: small text utilities."""
from textkit.slug import slugify
from textkit.wrap import wrap

__version__ = "1.2.0"


def normalize(s):
    """Collapse runs of whitespace into single spaces and strip the ends."""
    return " ".join(s.split())
PYEOF
cat > textkit/slug.py <<'PYEOF'
import re
import unicodedata

from textkit import normalize


def slugify(s):
    """Make a URL slug: lowercase ASCII (accents removed, other non-ASCII dropped),
    every run of characters that are not letters or digits becomes a single "-",
    and there is no leading or trailing "-"."""
    s = normalize(s).lower()
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode()
    s = re.sub(r"[^a-z0-9]", "-", s)
    return s.strip("-")
PYEOF
cat > textkit/wrap.py <<'PYEOF'
def wrap(text, width):
    """Greedy word wrap. Returns a list of lines, each at most `width` characters,
    except that a word longer than `width` is put on a line of its own, unbroken.
    Words are separated by single spaces in the output and no word is ever dropped."""
    lines, cur = [], ""
    for word in text.split():
        if not cur:
            cur = word
        elif len(cur) + 1 + len(word) <= width:
            cur += " " + word
        else:
            lines.append(cur)
            cur = word if len(word) <= width else ""
    return lines
PYEOF
cat > tests/test_textkit.py <<'PYEOF'
import unittest

from textkit import normalize, slugify, wrap


class TestNormalize(unittest.TestCase):
    def test_spaces(self):
        self.assertEqual(normalize("  a \t b\n"), "a b")


class TestSlug(unittest.TestCase):
    def test_basic(self):
        self.assertEqual(slugify("Hello World"), "hello-world")

    def test_collapses_separators(self):
        self.assertEqual(slugify("Rock & Roll -- Live!"), "rock-roll-live")


class TestWrap(unittest.TestCase):
    def test_simple(self):
        self.assertEqual(wrap("the quick brown fox", 10), ["the quick", "brown fox"])

    def test_keeps_last_word(self):
        self.assertEqual(wrap("a bb ccc", 4), ["a bb", "ccc"])


if __name__ == "__main__":
    unittest.main()
PYEOF
cat > setup.cfg <<'EOF'
[metadata]
name = textkit
version = 1.2.0
description = Small text utilities

[options]
packages = textkit
EOF
cat > docs/conf.py <<'EOF'
project = "textkit"
author = "Maintainer"
release = "1.2.0"
EOF
cat > CHANGELOG.md <<'EOF'
# Changelog

## 1.2.0
- Add wrap()

## 1.1.0
- Add slugify()
EOF
printf 'test:\n\tpython3 -m unittest discover -s tests\n' > Makefile
git add . && git commit -qm "textkit 1.2.0" && git tag v1.2.0
