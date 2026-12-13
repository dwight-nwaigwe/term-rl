python3 -I - <<'EOF'
import sys
import os, random
rng = random.Random(808)
files = {}
for path in ["src/app.py", "src/util/strings.py", "src/util/io_helpers.py", "src/models/user.py",
             "src/models/order.py", "src/notes.md", "src/legacy/old.txt", "src/cli.py"]:
    lines = []
    for i in range(rng.randint(15, 40)):
        r = rng.random()
        if r < 0.12:
            lines.append(f"    # TODO: handle case {i}")
        elif r < 0.18:
            lines.append(f"    # todo maybe later {i}")
        elif r < 0.22:
            lines.append(f"    x = 'TODO list item {i}'")
        else:
            lines.append(f"    value_{i} = compute({i})")
    files[path] = "\n".join(lines) + "\n"
want = []
for p in sorted(files):
    if p.endswith(".py"):
        want += [f"{p}:{i}" for i, l in enumerate(files[p].splitlines(), 1) if "TODO" in l]
for p, s in files.items():
    if open(p).read() != s:
        sys.exit(f"{p} was modified")
try:
    got = [l.strip() for l in open("todo.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("todo.txt missing")
if got != want:
    sys.exit(f"expected {len(want)} lines starting {want[:3]}, got {len(got)} starting {got[:3]}")
EOF
