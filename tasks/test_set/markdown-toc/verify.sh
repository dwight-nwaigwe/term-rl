[ "$(sha256sum < 'guide.md' 2>/dev/null | cut -d" " -f1)" = "6d3bb8da91840150961100a6240ae472795a4654ce0fbf55d971ffc52de1122a" ] || { echo "guide.md was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["- [Getting Started](#getting-started)", "  - [Install the CLI](#install-the-cli)",
        "  - [Configure Credentials & Keys](#configure-credentials--keys)",
        "- [Deploying to Production!](#deploying-to-production)", "  - [Rolling Back (v2.x)](#rolling-back-v2x)",
        "- [FAQ](#faq)"]
try:
    got = [l.rstrip() for l in open("toc.md").read().splitlines() if l.strip()]
except OSError:
    sys.exit("toc.md missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
