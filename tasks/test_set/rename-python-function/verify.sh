python3 -I - <<'EOF'
import re, sys
files = {
    "proj/users.py": "def get_user(uid):\n    return {'id': uid}\n\n\ndef get_user_id(u):\n    return u['id']\n\n\ndef get_username(u):\n    return 'user%d' % get_user_id(u)\n",
    "proj/api.py": "from users import get_user, get_username\n\n\ndef handler(uid):\n    u = get_user(uid)\n    return get_username(u)\n",
    "proj/report.py": "import users\n\n# get_user is the main lookup\nrows = [users.get_user(i) for i in range(3)]\nlabel = 'call get_user()'\n",
    "proj/README.md": "Use get_user(uid) to look up a user.\n",
}
for p, s in files.items():
    want = re.sub(r"\bget_user\b", "fetch_user", s) if p.endswith(".py") else s
    try:
        got = open(p).read()
    except OSError:
        sys.exit(f"{p} missing")
    if got != want:
        sys.exit(f"{p} does not have the expected content")
sys.path.insert(0, "proj")
import api
if api.handler(5) != "user5":
    sys.exit("api.handler no longer works")
EOF
