python3 -I - <<'EOF'
import os, sys
want_broken = sorted(["site/a/dangling", "site/a/chain_to_dangling", "site/c/absolute_broken", "site/a/b/gone_link", "site/c/self_loop"])
keep = {"site/a/ok_link": "file.txt", "site/a/b/to_shared": "../../../shared/data.txt", "site/c/dir_link": "../a", "site/a/chain_ok": "ok_link"}
for p in want_broken:
    if os.path.lexists(p):
        sys.exit(f"{p} still exists")
for p, t in keep.items():
    if not os.path.islink(p) or os.readlink(p) != t:
        sys.exit(f"{p} was removed or changed")
if open("site/a/file.txt").read() != "hi\n" or open("shared/data.txt").read() != "data\n":
    sys.exit("a regular file was changed")
try:
    got = [l.strip() for l in open("broken.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("broken.txt missing")
if got != want_broken:
    sys.exit(f"broken.txt: expected {want_broken}, got {got}")
EOF
