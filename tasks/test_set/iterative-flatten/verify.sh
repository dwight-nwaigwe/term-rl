python3 -I - <<'EOF'
import copy, sys
sys.path.insert(0, "util")
from flat import flatten
cases = [([1, [2, [3, 4], 5], [], [[6]]], [1, 2, 3, 4, 5, 6]), ([(1, 2), "ab", [None, [0, ["x"]]]], [(1, 2), "ab", None, 0, "x"]), ([], [])]
for x, want in cases:
    orig = copy.deepcopy(x)
    if flatten(x) != want or x != orig:
        sys.exit(f"flatten({orig}) gave {flatten(orig)}, expected {want}")
deep = cur = []
for i in range(20000):
    cur.append(i)
    nxt = []
    cur.append(nxt)
    cur = nxt
cur.append("end")
try:
    r = flatten(deep)
except RecursionError:
    sys.exit("RecursionError on deep input")
if r != list(range(20000)) + ["end"]:
    sys.exit("wrong result on deep input")
EOF
