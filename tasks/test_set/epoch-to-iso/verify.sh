[ "$(sha256sum < 'events.log' 2>/dev/null | cut -d" " -f1)" = "190e189f6fae46ef980d8a3293bbf00b8cfafc093672ec57649a68a32964d098" ] || { echo "events.log was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys, time
want = []
for line in open("events.log"):
    ts, ev = line.rstrip("\n").split("|", 1)
    t = int(ts) // 1000 if len(ts) == 13 else int(ts)
    want.append(time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(t)) + "|" + ev)
try:
    got = [l.rstrip() for l in open("events_iso.log").read().splitlines() if l.strip()]
except OSError:
    sys.exit("events_iso.log missing")
if got != want:
    bad = next((i for i, (a, b) in enumerate(zip(got, want)) if a != b), min(len(got), len(want)))
    sys.exit(f"line {bad + 1} differs (or wrong line count): expected {want[bad] if bad < len(want) else None!r}")
EOF
