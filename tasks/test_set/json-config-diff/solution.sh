python3 - <<'EOF'
import json
out = []
def walk(a, b, pre):
    for k in sorted(set(a) | set(b)):
        p = pre + k
        if k not in b:
            out.append(("-", p))
        elif k not in a:
            out.append(("+", p))
        elif isinstance(a[k], dict) and isinstance(b[k], dict):
            walk(a[k], b[k], p + ".")
        elif a[k] != b[k]:
            out.append(("~", p))
walk(json.load(open("old.json")), json.load(open("new.json")), "")
open("diff.txt", "w").write("".join(f"{s} {p}\n" for s, p in sorted(out, key=lambda x: x[1])))
EOF
