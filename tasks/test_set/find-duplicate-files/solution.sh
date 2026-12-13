python3 - <<'EOF'
import hashlib, os
groups = {}
for root, dirs, files in os.walk("photos"):
    for f in files:
        p = os.path.join(root, f)
        data = open(p, "rb").read()
        if data:
            groups.setdefault(hashlib.sha256(data).hexdigest(), []).append(p)
lines = sorted("\t".join(sorted(g)) for g in groups.values() if len(g) > 1)
open("dupes.txt", "w").write("".join(l + "\n" for l in lines))
EOF
