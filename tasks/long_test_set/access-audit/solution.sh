cd server
sed -i -E 's/^(cdiaz|eve):\$/\1:!$/' etc/shadow
python3 - <<'EOF'
import json, os
gone = {"cdiaz", "eve"}
lines = []
for l in open("etc/group").read().splitlines():
    p = l.split(":")
    p[3] = ",".join(m for m in p[3].split(",") if m and m not in gone)
    lines.append(":".join(p))
open("etc/group", "w").write("\n".join(lines) + "\n")
removed_sudo = 0
for f in os.listdir("etc/sudoers.d"):
    p = os.path.join("etc/sudoers.d", f)
    os.chmod(p, 0o640)
    out = []
    for l in open(p).read().splitlines():
        w = l.split()
        if w and not l.startswith("#") and (w[0] in gone or w[0].split(":")[-1] in gone and w[0].startswith("Defaults:")):
            removed_sudo += 1
            continue
        out.append(l)
    open(p, "w").write("\n".join(out) + "\n")
    os.chmod(p, 0o440)
gone_keys = set()
for u in gone:
    for l in open(f"home/{u}/.ssh/authorized_keys"):
        if l.strip() and not l.startswith("#"):
            gone_keys.add(l.split()[1])
removed_keys = 0
for u in os.listdir("home"):
    p = f"home/{u}/.ssh/authorized_keys"
    ls = open(p).read().splitlines()
    if u in gone:
        removed_keys += sum(1 for l in ls if l.strip() and not l.startswith("#"))
        open(p, "w").write("")
        continue
    keep = [l for l in ls if not (l.strip() and not l.startswith("#") and l.split()[1] in gone_keys)]
    removed_keys += len(ls) - len(keep)
    open(p, "w").write("\n".join(keep) + "\n")
uid0 = sorted(l.split(":")[0] for l in open("etc/passwd") if l.split(":")[2] == "0" and not l.startswith("root:"))
os.makedirs("../audit", exist_ok=True)
json.dump({"uid0_accounts": uid0, "locked_accounts": sorted(gone), "ssh_keys_removed": removed_keys,
           "sudo_rules_removed": removed_sudo}, open("../audit/report.json", "w"), indent=2)
EOF
