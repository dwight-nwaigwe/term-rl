[ "$(sha256sum < 'logs/auth.log' 2>/dev/null | cut -d" " -f1)" = "8366dad074e6c5048b9db732bec43d639baa72a3dc8b9cf5559d16d74cb70933" ] || { echo "logs/auth.log was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import re, sys
from collections import Counter
c = Counter(m.group(2) for m in re.finditer(r"Failed password for (invalid user )?(\S+) from", open("logs/auth.log").read()))
want = [f"{u} {n}" for u, n in sorted(c.items(), key=lambda kv: (-kv[1], kv[0])) if n >= 3]
try:
    got = [" ".join(l.split()) for l in open("failed_users.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("failed_users.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
