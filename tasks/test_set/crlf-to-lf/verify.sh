python3 -I - <<'EOF'
import sys
import os, random
rng = random.Random(505)
words = "alpha beta gamma delta epsilon zeta eta theta iota kappa".split()
files = {}
for path in ["docs/readme.txt", "docs/notes/meeting notes.txt", "docs/notes/todo.txt",
             "docs/archive/2023/old report.txt", "docs/archive/2023/log.TXT", "docs/plain.txt"]:
    lines = [" ".join(rng.choice(words) for _ in range(rng.randint(3, 9))) for _ in range(rng.randint(5, 20))]
    eol = b"\n" if path == "docs/plain.txt" else b"\r\n"
    files[path] = eol.join(l.encode() for l in lines) + eol
files["docs/image.bin"] = bytes(rng.randint(0, 255) for _ in range(300)) + b"\r\n\r\n" + bytes(range(40))
files["docs/notes/table.csv"] = b"a,b\r\n1,2\r\n"
for p, b in files.items():
    want = b.replace(b"\r\n", b"\n") if p.endswith(".txt") else b
    try:
        got = open(p, "rb").read()
    except OSError:
        sys.exit(f"{p} missing")
    if got != want:
        sys.exit(f"{p} has the wrong content")
EOF
