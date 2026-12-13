python3 - <<'EOF'
import random
from datetime import datetime, timedelta, timezone
rng = random.Random(2929)
def gen(tag, tz, n):
    out = []
    t = datetime(2024, 6, 1, 8, 0, tzinfo=timezone.utc)
    for i in range(n):
        t += timedelta(seconds=rng.randint(1, 240))
        local = t.astimezone(timezone(timedelta(hours=tz)))
        out.append((t, f"{local.isoformat()} {tag} event {i} {rng.choice(['ok', 'retry', 'fail'])}"))
    return out
a = gen("web1", 2, 80)
b = gen("web2", -5, 70)
open("web1.log", "w").write("".join(l + "\n" for _, l in a))
open("web2.log", "w").write("".join(l + "\n" for _, l in b))
EOF
