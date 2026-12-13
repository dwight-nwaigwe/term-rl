python3 - <<'EOF'
groups = [l.strip().split(":") for l in open("etc/group") if l.strip()]
gid_name = {g[2]: g[0] for g in groups}
out = []
for l in open("etc/passwd"):
    u = l.strip().split(":")
    if int(u[2]) >= 1000 and u[0] != "nobody":
        gs = {gid_name[u[3]]} | {g[0] for g in groups if u[0] in g[3].split(",")}
        out.append(f"{u[0]}: {','.join(sorted(gs))}")
open("groups_report.txt", "w").write("\n".join(sorted(out)) + "\n")
EOF
