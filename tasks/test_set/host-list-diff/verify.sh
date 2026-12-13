[ "$(sha256sum < 'old_hosts.txt' 2>/dev/null | cut -d" " -f1)" = "bc261e47a71db11f679443e7286f7c10a0859857b566eb4293abab788f08d954" ] || { echo "old_hosts.txt was modified or removed"; exit 1; }
[ "$(sha256sum < 'new_hosts.txt' 2>/dev/null | cut -d" " -f1)" = "fd6437f5194548be608eacbcd29d53d04f3e9e0d581a911053a828af79014eb4" ] || { echo "new_hosts.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
def load(p):
    return {l.strip().lower() for l in open(p, newline="").read().splitlines() if l.strip()}
old, new = load("old_hosts.txt"), load("new_hosts.txt")
for name, want in [("added.txt", sorted(new - old)), ("removed.txt", sorted(old - new))]:
    try:
        got = [l.strip() for l in open(name).read().splitlines() if l.strip()]
    except OSError:
        sys.exit(f"{name} missing")
    if got != want:
        sys.exit(f"{name}: expected {want}, got {got}")
EOF
