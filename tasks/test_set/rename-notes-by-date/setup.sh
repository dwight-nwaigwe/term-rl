mkdir notes
python3 - <<'EOF'
import random
rng = random.Random(2323)
notes = {}
for name in ["standup.txt", "retro.txt", "planning.txt", "1on1 with sam.txt", "incident.txt", "ideas.txt"]:
    d = f"2024-{rng.randint(1, 12):02d}-{rng.randint(1, 28):02d}"
    body = f"Title: {name[:-4]}\nDate: {d}\n\nmentioned on 2023-01-01 in passing\n"
    notes[name] = (d, body)
for n, (d, b) in notes.items():
    open("notes/" + n, "w").write(b)
EOF
