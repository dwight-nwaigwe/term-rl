[ "$(sha256sum < 'sales.tsv' 2>/dev/null | cut -d" " -f1)" = "9ec1c4c572b52c70b29ef29ae4dbc19fb30f9c3c5e46f52a7d431ff4abefc0dc" ] || { echo "sales.tsv was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
t = {}
for l in open("sales.tsv").read().splitlines()[1:]:
    r, q, a = l.split("\t")
    t.setdefault(r, {"Q1": 0, "Q2": 0, "Q3": 0, "Q4": 0})[q] += int(a)
want = ["region,Q1,Q2,Q3,Q4"] + [",".join([r] + [str(t[r][q]) for q in ("Q1", "Q2", "Q3", "Q4")]) for r in sorted(t)]
try:
    got = [l.strip() for l in open("pivot.csv").read().splitlines() if l.strip()]
except OSError:
    sys.exit("pivot.csv missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
