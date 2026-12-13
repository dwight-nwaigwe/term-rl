python3 - <<'EOF'
import base64
vals = [("DB_USER", "app"), ("DB_PASSWORD", "s3cr3t=with=equals"), ("API_TOKEN", "tok_9f8e7d"), ("SMTP_HOST", "mail.example.org")]
lines = ["apiVersion: v1", "kind: Secret", "metadata:", "  name: app-secrets", "  labels:", "    team: c3VwcG9ydA==", "type: Opaque", "data:"]
lines += [f"  {k}: {base64.b64encode(v.encode()).decode()}" for k, v in vals]
open("secrets.yaml", "w").write("\n".join(lines) + "\n")
EOF
