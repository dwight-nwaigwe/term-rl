cd incident
python3 - <<'EOF'
import csv, glob, gzip, json, re
def lines(svc):
    out = []
    for f in sorted(glob.glob(f"logs/{svc}.log*")):
        op = gzip.open if f.endswith(".gz") else open
        out += op(f, "rt").read().splitlines()
    return sorted(out)
gw = lines("gateway")
first = next(l for l in gw if int(re.search(r"status=(\d+)", l).group(1)) >= 500 and l.split("T")[1] >= "12:00:00Z")
ft, rid = first.split()[0], re.search(r"req=(\S+)", first).group(1)
chain = ["gateway", "orders", "payments"] if "path=/checkout" in first else ["gateway", "orders"]
root, err = None, None
for svc in chain[1:]:
    for l in lines(svc):
        if f"ERROR req={rid} " in l:
            root, err = svc, l.split(f"req={rid} ", 1)[1]
            break
deps = [l.split() for l in open("deploys.log")]
bad = [d for d in deps if d[2] == root and d[0] < ft][-1]
nxt = next(d for d in deps if d[2] == root and d[0] > bad[0])
counts = {}
for l in gw:
    t = l.split()[0]
    if ft <= t < nxt[0] and int(re.search(r"status=(\d+)", l).group(1)) >= 500:
        u = re.search(r"upstream=(\S+)", l).group(1)
        counts[u] = counts.get(u, 0) + 1
json.dump({"first_error": ft, "request_id": rid, "root_service": root, "root_error": err,
           "bad_deploy": f"{bad[2]} {bad[3]}"}, open("report.json", "w"), indent=2)
with open("out/errors_by_upstream.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["upstream", "count"])
    for u in sorted(counts):
        w.writerow([u, counts[u]])
with open("INCIDENTS.md", "a") as f:
    f.write(f"- 2024-05-14 {bad[2]} {bad[3]}: {err} ({sum(counts.values())} failed requests)\n")
EOF
