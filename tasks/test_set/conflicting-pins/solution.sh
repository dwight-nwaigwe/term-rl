python3 - <<'EOF'
import glob, os
pins = {}
for f in sorted(glob.glob("services/*/requirements.txt")):
    svc = os.path.basename(os.path.dirname(f))
    for l in open(f):
        l = l.split("#")[0].strip()
        if "==" in l:
            n, v = l.split("==")
            pins.setdefault(n.strip().lower().replace("_", "-"), {}).setdefault(v.strip(), []).append(svc)
out = []
for n in sorted(pins):
    if len(pins[n]) > 1:
        vs = sorted(pins[n], key=lambda v: tuple(int(x) for x in v.split(".")))
        out.append(f"{n}: " + " ".join(f"{v}={','.join(sorted(pins[n][v]))}" for v in vs))
open("conflicts.txt", "w").write("\n".join(out) + "\n")
EOF
