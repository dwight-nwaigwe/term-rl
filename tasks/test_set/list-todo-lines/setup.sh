python3 - <<'EOF'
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
for p, s in files.items():
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "w").write(s)
EOF
