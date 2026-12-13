python3 - <<'EOF'
import functools, re
def key(v):
    core, _, pre = v.split("+")[0].partition("-")
    nums = tuple(int(x) for x in core.split("."))
    if not pre:
        return (nums, 1, ())
    ids = tuple((0, int(p), "") if p.isdigit() else (1, 0, p) for p in pre.split("."))
    return (nums, 0, ids)
vs = [l.strip() for l in open("versions.txt") if l.strip()]
open("sorted_versions.txt", "w").write("".join(v + "\n" for v in sorted(vs, key=key)))
EOF
