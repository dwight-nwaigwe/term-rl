python3 - <<'EOF'
import heapq
g = {}
for l in open("roads.csv").read().splitlines()[1:]:
    a, b, k = l.split(",")
    g.setdefault(a, []).append((b, int(k))); g.setdefault(b, []).append((a, int(k)))
pq, seen = [(0, "Ashford", ["Ashford"])], set()
while pq:
    d, n, path = heapq.heappop(pq)
    if n in seen:
        continue
    seen.add(n)
    if n == "Kingsbridge":
        open("route.txt", "w").write(" -> ".join(path) + f"\ntotal {d}\n")
        break
    for m, k in g[n]:
        heapq.heappush(pq, (d + k, m, path + [m]))
EOF
