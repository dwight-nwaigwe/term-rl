python3 - <<'EOF'
import heapq
deps = {}
for l in open("deps.txt"):
    if ":" in l:
        p, d = l.split(":", 1)
        deps[p.strip()] = set(d.split())
for ds in list(deps.values()):
    for d in ds:
        deps.setdefault(d, set())
ready = [p for p, d in deps.items() if not d]
heapq.heapify(ready)
out, done = [], set()
while ready:
    p = heapq.heappop(ready)
    out.append(p); done.add(p)
    for q, d in deps.items():
        if q not in done and q not in ready and d <= done:
            heapq.heappush(ready, q)
open("build_order.txt", "w").write("\n".join(out) + "\n")
EOF
