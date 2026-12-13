python3 - <<'EOF'
import re
out, fence = [], False
for line in open("guide.md"):
    line = line.rstrip("\n")
    if line.startswith("```"):
        fence = not fence
        continue
    m = re.match(r"(##|###) (.+)$", line)
    if m and not fence:
        t = m.group(2).strip()
        a = re.sub(r"[^a-z0-9 -]", "", t.lower()).replace(" ", "-")
        out.append(("  " if m.group(1) == "###" else "") + f"- [{t}](#{a})")
open("toc.md", "w").write("\n".join(out) + "\n")
EOF
