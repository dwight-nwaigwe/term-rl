cd svc 2>/dev/null || { echo "svc/ missing"; exit 1; }
fail() { echo "$1"; exit 1; }
[ "$(git rev-list --count dev)" = 5 ] && [ "$(git log -1 --format=%s dev)" = "Add another flag" ] || fail "dev changed"
[ "$(git rev-list --count release)" = 2 ] || fail "release should have exactly one new commit"
git cat-file -e release:flags.py 2>/dev/null && fail "release contains changes from other dev commits (flags.py)"
python3 -I - <<'EOF' || exit 1
import subprocess, sys
src = subprocess.run(["git", "show", "release:server.py"], capture_output=True, text=True).stdout
ns = {}
exec(src, ns)
if ns["parse_port"]("host") != 80 or ns["parse_port"]("host:8080") != 8080:
    sys.exit("release's parse_port() is not fixed")
if ns["banner"]() != "svc 1.0":
    sys.exit("release picked up the dev version bump")
EOF
