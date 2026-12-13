python3 - <<'EOF'
groups, seen = {}, set()
for w in (l.strip() for l in open("words.txt") if l.strip()):
    if w.lower() in seen:
        continue
    seen.add(w.lower())
    groups.setdefault("".join(sorted(w.lower())), []).append(w)
open("anagrams.txt", "w").write("".join(" ".join(g) + "\n" for g in groups.values() if len(g) > 1))
EOF
