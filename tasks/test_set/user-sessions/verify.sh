[ "$(sha256sum < 'clicks.log' 2>/dev/null | cut -d" " -f1)" = "c268769715112673e6e65f2a138d643302b60f3e73f675e1fa809e56fecf6e82" ] || { echo "clicks.log was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
by = {}
for l in open("clicks.log"):
    t, u = l.split()
    by.setdefault(u, []).append(int(t))
want = []
for u in sorted(by):
    ts = by[u]
    sessions, total, start = 0, 0, None
    for i, t in enumerate(ts):
        if i == 0 or t - ts[i - 1] > 1800:
            if start is not None:
                total += ts[i - 1] - start
            sessions += 1; start = t
    total += ts[-1] - start
    want.append(f"{u} {sessions} {total}")
try:
    got = [" ".join(l.split()) for l in open("sessions.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("sessions.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
