python3 - <<'EOF'
from collections import defaultdict
t = defaultdict(lambda: defaultdict(int))
for l in open("sales.tsv").read().splitlines()[1:]:
    r, q, a = l.split("\t")
    t[r][q] += int(a)
with open("pivot.csv", "w") as f:
    f.write("region,Q1,Q2,Q3,Q4\n")
    for r in sorted(t):
        f.write(",".join([r] + [str(t[r][q]) for q in ("Q1", "Q2", "Q3", "Q4")]) + "\n")
EOF
