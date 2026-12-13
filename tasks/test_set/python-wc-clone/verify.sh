[ -f wc.py ] || { echo "wc.py missing"; exit 1; }
python3 -I - <<'EOF'
import os, subprocess, sys, tempfile
d = tempfile.mkdtemp()
files = {"a.txt": b"one two\nthree\n", "b.txt": b"  spaced   out words\n\n\nno newline at end", "c.txt": b"", "d.txt": "caf\u00e9 \u00fcber\n".encode()}
for n, b in files.items():
    open(os.path.join(d, n), "wb").write(b)
def counts(b):
    return [b.count(b"\n"), len(b.split()), len(b)]
def want(flags, names):
    sel = [f in flags for f in "lwc"] if flags else [True] * 3
    out, tot = [], [0, 0, 0]
    for n in names:
        c = counts(files[n]); tot = [x + y for x, y in zip(tot, c)]
        out.append(" ".join(str(v) for v, s in zip(c, sel) if s) + " " + os.path.join(d, n))
    if len(names) > 1:
        out.append(" ".join(str(v) for v, s in zip(tot, sel) if s) + " total")
    return out
for flags, names in [("", ["a.txt"]), ("l", ["b.txt"]), ("wc", ["a.txt", "b.txt", "c.txt"]), ("", ["d.txt", "a.txt"]), ("c", ["d.txt"]), ("lc", ["c.txt"])]:
    args = ["python3", os.path.abspath("wc.py")] + [f"-{f}" for f in flags] + [os.path.join(d, n) for n in names]
    r = subprocess.run(args, capture_output=True, text=True, timeout=20)
    got = [" ".join(l.split()) for l in r.stdout.splitlines() if l.strip()]
    if r.returncode != 0 or got != want(flags, names):
        sys.exit(f"wc.py {' '.join(args[2:])}: got {got}, expected {want(flags, names)}")
EOF
