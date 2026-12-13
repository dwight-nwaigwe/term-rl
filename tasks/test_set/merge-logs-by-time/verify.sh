[ "$(sha256sum < 'web1.log' 2>/dev/null | cut -d" " -f1)" = "07b9bcdd9a71d163e85d1c589c0009b0d150609118f070756e16b788f5779bf3" ] || { echo "web1.log was modified or removed"; exit 1; }
[ "$(sha256sum < 'web2.log' 2>/dev/null | cut -d" " -f1)" = "c6b288aaf63a3f5074ae494d2ca1dffca1e4094238fc15ea0d4b1c5f7978ae31" ] || { echo "web2.log was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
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
want = [l for _, l in sorted(a + b, key=lambda x: x[0])]
try:
    got = [l.rstrip("\n") for l in open("merged.log").read().splitlines() if l.strip()]
except OSError:
    sys.exit("merged.log missing")
if got != want:
    bad = next((i for i, (x, y) in enumerate(zip(got, want)) if x != y), min(len(got), len(want)))
    sys.exit(f"line {bad + 1} is out of order or wrong (expected {len(want)} lines, got {len(got)})")
EOF
