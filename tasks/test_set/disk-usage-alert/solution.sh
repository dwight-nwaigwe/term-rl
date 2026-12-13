python3 - <<'EOF'
rows = []
for line in open("df.txt").read().splitlines()[1:]:
    parts = line.split(None, 5)
    pct = int(parts[4].rstrip("%"))
    if pct >= 85:
        rows.append((-pct, parts[5]))
open("full_mounts.txt", "w").write("".join(m + "\n" for _, m in sorted(rows)))
EOF
