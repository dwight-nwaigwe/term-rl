python3 - <<'EOF'
import re
bad = []
for line in open("users.txt"):
    u, p = line.rstrip("\n").split(":", 1)
    ok = len(p) >= 12 and re.search("[A-Z]", p) and re.search("[a-z]", p) and re.search("[0-9]", p) and u.lower() not in p.lower()
    if not ok:
        bad.append(u)
open("weak_users.txt", "w").write("".join(u + "\n" for u in sorted(bad)))
EOF
