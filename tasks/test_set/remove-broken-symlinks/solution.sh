python3 - <<'EOF'
import os
broken = []
for root, dirs, files in os.walk("site"):
    for n in dirs + files:
        p = os.path.join(root, n)
        if os.path.islink(p) and not os.path.exists(p):
            broken.append(p)
for p in broken:
    os.remove(p)
open("broken.txt", "w").write("".join(p + "\n" for p in sorted(broken)))
EOF
