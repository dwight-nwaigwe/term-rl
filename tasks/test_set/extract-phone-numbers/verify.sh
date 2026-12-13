[ "$(sha256sum < 'contacts.txt' 2>/dev/null | cut -d" " -f1)" = "5c906f7ffb460397cadb42acb046b960676253d682e938d5928ac41bd93f5f07" ] || { echo "contacts.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["+16025550142", "+14805550199", "+16235550177", "+16025550150"]
try:
    got = [l.strip() for l in open("phones.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("phones.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
