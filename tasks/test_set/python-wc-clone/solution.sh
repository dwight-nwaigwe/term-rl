cat > wc.py <<'EOF'
import argparse

ap = argparse.ArgumentParser()
ap.add_argument("-l", action="store_true")
ap.add_argument("-w", action="store_true")
ap.add_argument("-c", action="store_true")
ap.add_argument("files", nargs="+")
a = ap.parse_args()
sel = [a.l, a.w, a.c] if (a.l or a.w or a.c) else [True, True, True]
tot = [0, 0, 0]
for f in a.files:
    b = open(f, "rb").read()
    n = [b.count(b"\n"), len(b.split()), len(b)]
    tot = [x + y for x, y in zip(tot, n)]
    print(" ".join(str(v) for v, s in zip(n, sel) if s), f)
if len(a.files) > 1:
    print(" ".join(str(v) for v, s in zip(tot, sel) if s), "total")
EOF
