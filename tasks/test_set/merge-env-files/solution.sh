python3 - <<'EOF'
vals = {}
for f in ["defaults.env", "override.env"]:
    for line in open(f):
        line = line.strip()
        if line and not line.startswith("#"):
            k, v = line.split("=", 1)
            vals[k] = v
open("final.env", "w").write("".join(f"{k}={vals[k]}\n" for k in sorted(vals)))
EOF
