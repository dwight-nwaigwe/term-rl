python3 - <<'EOF'
import re
pat = re.compile(r"(?<![\w#-])(?:\+?1[ .-])?\(?(\d{3})\)?[ .-](\d{3})[ .-](\d{4})(?![\w-])")
out = []
for m in pat.finditer(open("contacts.txt").read()):
    n = "+1" + "".join(m.groups())
    if n not in out:
        out.append(n)
open("phones.txt", "w").write("\n".join(out) + "\n")
EOF
