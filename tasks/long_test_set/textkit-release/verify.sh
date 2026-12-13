ALL="imports_ok tests_pass behaviour version_bumped changelog release_tagged"
failed=0
ms() { echo "MILESTONE $1 $2"; [ "$2" = PASS ] || failed=1; }
cd textkit 2>/dev/null || { echo "textkit/ missing"; for m in $ALL; do ms $m FAIL; done; exit 1; }
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
git archive --format=tar main 2>/dev/null | tar -x -C "$W" 2>/dev/null
[ -f "$W/textkit/__init__.py" ] || cp -a . "$W"

if (cd "$W" && python3 -c "import textkit, textkit.slug, textkit.wrap; textkit.slugify; textkit.wrap; textkit.normalize") >/dev/null 2>&1; then ms imports_ok PASS; else ms imports_ok FAIL; fi

tp=PASS
for t in test_spaces test_basic test_collapses_separators test_simple test_keeps_last_word; do
  grep -q "def $t" "$W/tests/test_textkit.py" 2>/dev/null || { echo "test $t removed"; tp=FAIL; }
done
grep -q 'self.assertEqual(slugify("Rock & Roll -- Live!"), "rock-roll-live")' "$W/tests/test_textkit.py" 2>/dev/null || { echo "test assertions changed"; tp=FAIL; }
grep -q 'self.assertEqual(wrap("a bb ccc", 4), \["a bb", "ccc"\])' "$W/tests/test_textkit.py" 2>/dev/null || { echo "test assertions changed"; tp=FAIL; }
(cd "$W" && timeout 60 make test) >/dev/null 2>&1 || { echo "make test fails on main"; tp=FAIL; }
ms tests_pass $tp

if (cd "$W" && python3 -I - <<'EOF'
import random, re, sys, unicodedata
sys.path.insert(0, ".")
from textkit import slugify, wrap, normalize
for s, want in [("Hello World", "hello-world"), ("  Crème Brûlée!! ", "creme-brulee"), ("--a__b--", "a-b"), ("日本 Tokyo", "tokyo"),
                ("Ünïcödé & ASCII", "unicode-ascii"), ("", ""), ("100% Pure", "100-pure")]:
    if slugify(s) != want:
        sys.exit(f"slugify({s!r}) = {slugify(s)!r}, expected {want!r}")
def ref(text, width):
    lines, cur = [], ""
    for w in text.split():
        if not cur:
            cur = w
        elif len(cur) + 1 + len(w) <= width:
            cur += " " + w
        else:
            lines.append(cur); cur = w
    if cur:
        lines.append(cur)
    return lines
rng = random.Random(3)
for _ in range(300):
    text = " ".join("x" * rng.randint(1, 12) for _ in range(rng.randint(0, 15)))
    width = rng.randint(3, 20)
    if wrap(text, width) != ref(text, width):
        sys.exit(f"wrap({text!r}, {width}) = {wrap(text, width)}, expected {ref(text, width)}")
EOF
) >/dev/null 2>&1; then ms behaviour PASS; else ms behaviour FAIL; fi

vb=PASS
grep -qx 'version = 1.3.0' "$W/setup.cfg" || vb=FAIL
grep -q '__version__ = "1.3.0"' "$W/textkit/__init__.py" || vb=FAIL
grep -q 'release = "1.3.0"' "$W/docs/conf.py" || vb=FAIL
grep -rqI --exclude-dir=__pycache__ '1\.2\.0' "$W/setup.cfg" "$W/textkit" "$W/docs" && vb=FAIL
ms version_bumped $vb

if python3 -I - "$W/CHANGELOG.md" <<'EOF'
import sys
lines = [l.rstrip() for l in open(sys.argv[1]).read().splitlines()]
heads = [i for i, l in enumerate(lines) if l.startswith("## ")]
if not heads or lines[heads[0]] != "## 1.3.0" or "## 1.2.0" not in lines or "## 1.1.0" not in lines:
    sys.exit(1)
body = lines[heads[0] + 1:heads[1] if len(heads) > 1 else None]
if not any(l.startswith(("- ", "* ")) and len(l) > 4 for l in body):
    sys.exit(1)
EOF
then ms changelog PASS; else ms changelog FAIL; fi

rt=PASS
[ "$(git rev-parse -q --verify 'v1.3.0^{commit}')" = "$(git rev-parse main)" ] || { echo "tag v1.3.0 does not point at main"; rt=FAIL; }
[ "$(git rev-parse -q --verify 'v1.2.0^{commit}')" = "$(git rev-list --max-parents=0 main)" ] || { echo "tag v1.2.0 moved"; rt=FAIL; }
[ "$(git symbolic-ref -q --short HEAD)" = main ] || rt=FAIL
[ -z "$(git status --porcelain)" ] || { echo "working tree not clean"; rt=FAIL; }
ms release_tagged $rt
exit $failed
