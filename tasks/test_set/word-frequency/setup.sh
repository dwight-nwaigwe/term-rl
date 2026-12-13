python3 - <<'EOF'
import random
rng = random.Random(707)
vocab = ("the a of and to in is it that was he she they we you on with as for at by from "
         "river stone light dark night morning tower garden letter window").split()
weights = [30, 22, 18, 18, 15, 12, 12, 11, 11, 9, 9, 9, 8, 8, 8, 6, 6, 5, 5, 5, 4, 4,
           3, 3, 3, 3, 2, 2, 2, 2, 2, 2]
out = []
for _ in range(300):
    sent = rng.choices(vocab, weights, k=rng.randint(4, 14))
    sent[0] = sent[0].capitalize()
    s = " ".join(sent)
    if rng.random() < 0.2:
        s += ", don't you think"
    out.append(s + rng.choice([".", "!", "?", "..."]))
text = ""
for i, s in enumerate(out):
    text += s + ("\n" if i % 4 == 3 else " ")
open("book.txt", "w").write(text)
EOF
