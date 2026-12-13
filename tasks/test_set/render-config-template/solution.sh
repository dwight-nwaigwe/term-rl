python3 - <<'EOF'
import re
vals = dict(l.rstrip("\n").split("=", 1) for l in open("values.env") if "=" in l)
def sub(m):
    name, default = m.group(1), m.group(3)
    v = vals.get(name, "")
    return (v or default) if default is not None else v
t = open("template.conf").read()
open("rendered.conf", "w").write(re.sub(r"\$\{([A-Za-z_][A-Za-z0-9_]*)(:-([^}]*))?\}", sub, t))
EOF
