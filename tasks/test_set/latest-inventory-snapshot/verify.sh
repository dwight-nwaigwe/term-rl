[ "$(sha256sum < 'updates.csv' 2>/dev/null | cut -d" " -f1)" = "23e728f5b66ef352cd518a29a78e93f9d57933951f0517fb1bf1fe292f04096e" ] || { echo "updates.csv was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
best = {}
for l in open("updates.csv").read().splitlines()[1:]:
    sku, qty, ts = l.split(",")
    if sku not in best or ts > best[sku][1]:
        best[sku] = (qty, ts)
want = ["sku,qty,updated_at"] + [f"{s},{q},{t}" for s, (q, t) in sorted(best.items())]
try:
    got = [l.strip() for l in open("latest.csv").read().splitlines() if l.strip()]
except OSError:
    sys.exit("latest.csv missing")
if got != want:
    sys.exit(f"expected {len(want)} lines, got {len(got)} (or wrong rows)")
EOF
