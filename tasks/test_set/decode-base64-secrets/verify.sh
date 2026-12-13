[ "$(sha256sum < 'secrets.yaml' 2>/dev/null | cut -d" " -f1)" = "515ba7dfd95d7f9a37eefc3f6f8f21a028cc95c2cc5ce28a7a50eed681c8ed5c" ] || { echo "secrets.yaml was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["DB_USER=app", "DB_PASSWORD=s3cr3t=with=equals", "API_TOKEN=tok_9f8e7d", "SMTP_HOST=mail.example.org"]
try:
    got = [l.strip() for l in open("secrets.env").read().splitlines() if l.strip()]
except OSError:
    sys.exit("secrets.env missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
