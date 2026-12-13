python3 - <<'EOF'
from datetime import datetime, timedelta
def field(s, lo, hi):
    out = set()
    for part in s.split(","):
        rng, _, step = part.partition("/")
        a, b = (lo, hi) if rng == "*" else (tuple(map(int, rng.split("-"))) if "-" in rng else (int(rng), int(rng) if not step else hi))
        out |= set(range(a, b + 1, int(step) if step else 1))
    return out
lines = []
for expr in [l.strip() for l in open("schedules.txt") if l.strip()]:
    mi, h, dom, mon, dow = expr.split()
    M, H, D, MO, W = field(mi, 0, 59), field(h, 0, 23), field(dom, 1, 31), field(mon, 1, 12), field(dow, 0, 6)
    t, res = datetime(2024, 2, 27, 22, 30), []
    while len(res) < 3:
        t += timedelta(minutes=1)
        if t.minute in M and t.hour in H and t.day in D and t.month in MO and (t.weekday() + 1) % 7 in W:
            res.append(t.strftime("%Y-%m-%d %H:%M"))
    lines.append(expr + " -> " + ", ".join(res))
open("next_runs.txt", "w").write("\n".join(lines) + "\n")
EOF
