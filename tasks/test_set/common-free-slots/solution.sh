python3 - <<'EOF'
def m(t):
    h, mi = t.split(":"); return int(h) * 60 + int(mi)
busy = sorted((m(s), m(e)) for _, s, e in (l.strip().split(",") for l in open("busy.csv").read().splitlines()[1:]))
free, cur = [], m("09:00")
for s, e in busy:
    if s > cur:
        free.append((cur, min(s, m("17:00"))))
    cur = max(cur, e)
if cur < m("17:00"):
    free.append((cur, m("17:00")))
f = lambda x: f"{x // 60:02d}:{x % 60:02d}"
open("free_slots.txt", "w").write("".join(f"{f(a)}-{f(b)}\n" for a, b in free if b - a >= 30))
EOF
