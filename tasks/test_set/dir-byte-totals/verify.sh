[ "$(sha256sum < 'shared_big.dat' 2>/dev/null | cut -d" " -f1)" = "c7adf6280412b3f9acbd4759796fdb295f7894b4a2a7a9d3412b3c72d2434442" ] || { echo "shared_big.dat was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import os, sys
tot = {}
for d in sorted(os.listdir("data")):
    p = os.path.join("data", d)
    if os.path.isdir(p) and not os.path.islink(p):
        s = 0
        for root, dirs, files in os.walk(p):
            for f in files:
                fp = os.path.join(root, f)
                if not os.path.islink(fp) and os.path.isfile(fp):
                    s += os.path.getsize(fp)
        tot[d] = s
if len(tot) != 6:
    sys.exit("data/ was modified")
vals = sorted(tot.values())
if len(set(vals)) != len(vals):
    sys.exit("ambiguous sizes")
want = [f"{d} {n}" for d, n in sorted(tot.items(), key=lambda kv: -kv[1])]
try:
    got = [" ".join(l.split()) for l in open("sizes.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("sizes.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
