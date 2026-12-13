[ "$(sha256sum < 'etc/passwd' 2>/dev/null | cut -d" " -f1)" = "f58c63b24a908c6fcbdef4d0b2638fe69fa3f68906b7dbf667a3ae1b548488a3" ] || { echo "etc/passwd was modified or removed"; exit 1; }
[ "$(sha256sum < 'etc/group' 2>/dev/null | cut -d" " -f1)" = "f4bc296150c68640b9fd1a0abad10e68b09cf33f0918d4ed73fb69319c8e9ad7" ] || { echo "etc/group was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["alice: alice,docker,sudo,www-data", "bob: bob,devs,docker,users", "carol: devs,docker,users", "erin: devs,erin,sudo"]
try:
    got = [" ".join(l.split()) for l in open("groups_report.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("groups_report.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
