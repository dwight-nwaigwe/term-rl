[ "$(sha256sum < 'records.jsonl' 2>/dev/null | cut -d" " -f1)" = "e94ac209392ed5fdd4b243b0bcc03f4de52255c9ae0757b6caa400f20692492d" ] || { echo "records.jsonl was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["id:2", "id:3", "line:4", "id:5", "id:7", "id:8", "line:9", "line:10", "id:10", "id:12", "line:14", "id:14", "id:15"]
try:
    got = [l.strip() for l in open("invalid.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("invalid.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
