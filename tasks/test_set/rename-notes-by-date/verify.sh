python3 -I - <<'EOF'
import os, sys
import random
rng = random.Random(2323)
notes = {}
for name in ["standup.txt", "retro.txt", "planning.txt", "1on1 with sam.txt", "incident.txt", "ideas.txt"]:
    d = f"2024-{rng.randint(1, 12):02d}-{rng.randint(1, 28):02d}"
    body = f"Title: {name[:-4]}\nDate: {d}\n\nmentioned on 2023-01-01 in passing\n"
    notes[name] = (d, body)
want = {f"{d}_{n}": b for n, (d, b) in notes.items()}
got = sorted(os.listdir("notes")) if os.path.isdir("notes") else []
if got != sorted(want):
    sys.exit(f"notes/ should contain {sorted(want)}, found {got}")
for n, b in want.items():
    if open("notes/" + n).read() != b:
        sys.exit(f"notes/{n} content changed")
EOF
