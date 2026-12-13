[ "$(sha256sum < 'parser/test_loader.py' 2>/dev/null | cut -d" " -f1)" = "034fb6d26ffe804b1da783b107c7ba7ca85c21741947b0a6bb58ceacff955459" ] || { echo "parser/test_loader.py was modified or removed"; exit 1; }
cd parser 2>/dev/null || { echo "parser/ missing"; exit 1; }
python3 -m unittest -q >/dev/null 2>&1 || { echo "unit tests fail"; exit 1; }
python3 -I - <<'EOF'
import os, sys, tempfile
sys.path.insert(0, ".")
from loader import load_rows
cases = [
    ("a,b\n1,2\n", [{"a": "1", "b": "2"}]),
    ('q,n\n"He said ""hi"" ok",1\n', [{"q": 'He said "hi" ok', "n": "1"}]),
    ('x,y\n"line1\nline2",2\n3,4\n', [{"x": "line1\nline2", "y": "2"}, {"x": "3", "y": "4"}]),
    ('k,v\n"a,b,c","d"\n', [{"k": "a,b,c", "v": "d"}]),
    ("id,empty\n7,\n", [{"id": "7", "empty": ""}]),
]
for text, want in cases:
    fd, p = tempfile.mkstemp(suffix=".csv")
    with os.fdopen(fd, "w", newline="") as f:
        f.write(text)
    got = [dict(r) for r in load_rows(p)]
    os.remove(p)
    if got != want:
        sys.exit(f"load_rows on {text!r}: expected {want}, got {got}")
EOF
