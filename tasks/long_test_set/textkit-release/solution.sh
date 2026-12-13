cd textkit
make test || true
cat > textkit/text.py <<'EOF'
def normalize(s):
    '''Collapse runs of whitespace into single spaces and strip the ends.'''
    return " ".join(s.split())
EOF
python3 - <<'EOF'
p = "textkit/__init__.py"
s = open(p).read()
s = s.replace('from textkit.slug import slugify', 'from textkit.text import normalize\nfrom textkit.slug import slugify')
s = s.split("\n\ndef normalize")[0] + "\n"
open(p, "w").write(s)
p = "textkit/slug.py"
s = open(p).read().replace("from textkit import normalize", "from textkit.text import normalize")
s = s.replace('s = re.sub(r"[^a-z0-9]", "-", s)', 's = re.sub(r"[^a-z0-9]+", "-", s)')
open(p, "w").write(s)
p = "textkit/wrap.py"
s = open(p).read()
s = s.replace('            cur = word if len(word) <= width else ""\n    return lines', '            cur = word\n    if cur:\n        lines.append(cur)\n    return lines')
open(p, "w").write(s)
EOF
make test
sed -i 's/^version = 1.2.0/version = 1.3.0/' setup.cfg
sed -i 's/__version__ = "1.2.0"/__version__ = "1.3.0"/' textkit/__init__.py
sed -i 's/release = "1.2.0"/release = "1.3.0"/' docs/conf.py
python3 - <<'EOF'
s = open("CHANGELOG.md").read()
s = s.replace("## 1.2.0", "## 1.3.0\n- Fix circular import of normalize()\n- slugify() collapses runs of separators\n- wrap() no longer drops the last word or long words\n\n## 1.2.0", 1)
open("CHANGELOG.md", "w").write(s)
EOF
git add -A && git commit -qm "Release 1.3.0" && git tag v1.3.0
