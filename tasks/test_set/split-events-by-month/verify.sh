[ "$(sha256sum < 'events.csv' 2>/dev/null | cut -d" " -f1)" = "3ef3f18cd81a97d7dddb3f8da0adc0998ea5671f56f9c04d5d3547a7b4c476ad" ] || { echo "events.csv was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import os, sys
lines = open("events.csv").read().splitlines()
header, rows = lines[0], lines[1:]
want = {}
for r in rows:
    want.setdefault(r[:7] + ".csv", [header]).append(r)
if not os.path.isdir("out"):
    sys.exit("out/ missing")
if sorted(os.listdir("out")) != sorted(want):
    sys.exit(f"out/ should contain exactly {sorted(want)}, found {sorted(os.listdir('out'))}")
for name, w in want.items():
    got = [l.rstrip() for l in open(os.path.join("out", name)).read().splitlines() if l.strip()]
    if got != w:
        sys.exit(f"out/{name} has the wrong content")
EOF
