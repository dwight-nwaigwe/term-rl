mkdir -p incident/logs incident/out
cd incident
python3 - <<'EOF'
import gzip, os, random
rng = random.Random(5151)
DAY = "2024-05-14"
def ts(sec):
    return f"{DAY}T{sec // 3600:02d}:{sec % 3600 // 60:02d}:{sec % 60:02d}Z"
H = 3600
deploys = [(9 * H + 58 * 60, "orders", "v2.4.0"), (10 * H + 30 * 60, "payments", "v3.0.2"),
           (11 * H + 15 * 60, "gateway", "v1.9.1"), (12 * H + 40 * 60, "payments", "v3.1.0"),
           (13 * H + 10 * 60, "orders", "v2.4.1"), (14 * H + 21 * 60 + 30, "payments", "v3.1.1"),
           (15 * H + 5 * 60, "search", "v0.8.0")]
BAD_START = 12 * H + 52 * 60 + 13
FIX = 14 * H + 21 * 60 + 30
ROOT_ERR = "charge failed: KeyError: 'currency_code'"
upstream = {"/checkout": "orders", "/cart": "orders", "/search": "search", "/account": "accounts"}
reqs = []
t = 11 * H
while t < 15 * H + 30 * 60:
    t += rng.randint(3, 17)
    p = rng.choices(list(upstream), [4, 3, 3, 1])[0]
    reqs.append([t, f"req-{rng.getrandbits(32):08x}", p])
reqs.append([BAD_START, "req-5be7c0de", "/checkout"])
reqs.sort()
gw, orders, pay, search, accts = [], [], [], [], []
truth_errors = {}
first = None
for t, rid, p in reqs:
    st, ms = 200, rng.randint(20, 300)
    if p in ("/checkout", "/cart"):
        orders.append((t, f"INFO req={rid} handling {p}"))
    if p == "/checkout":
        failing = t == BAD_START or (BAD_START < t < FIX and rng.random() < 0.55)
        if failing:
            pay.append((t, f"ERROR req={rid} {ROOT_ERR}"))
            orders.append((t + 1, f"ERROR req={rid} payments call failed: HTTP 500"))
            st = 500
        else:
            if rng.random() < 0.1:
                pay.append((t, f"WARN req={rid} slow charge ({rng.randint(900, 2000)} ms)"))
            pay.append((t, f"INFO req={rid} charge ok amount={rng.randint(500, 90000)}"))
    if p == "/search":
        if (t < 12 * H and rng.random() < 0.03) or (BAD_START < t < FIX and rng.random() < 0.08):
            search.append((t, f"ERROR req={rid} index shard 3 timeout"))
            st = 504
    if p == "/account":
        accts.append((t, f"INFO req={rid} profile loaded"))
    if p == "/cart" and t < 11 * H + 40 * 60 and rng.random() < 0.05:
        orders.append((t, f"ERROR req={rid} inventory lookup failed"))
        st = 502
    if st >= 500 and t >= 12 * H and first is None:
        first = (t, rid)
    if st >= 500 and first is not None and t < FIX:
        truth_errors[upstream[p]] = truth_errors.get(upstream[p], 0) + 1
    gw.append((t, f"req={rid} method={'POST' if p == '/checkout' else 'GET'} path={p} upstream={upstream[p]} status={st} ms={ms}"))
def render(rows):
    return "".join(f"{ts(t)} {m}\n" for t, m in sorted(rows, key=lambda r: r[0]))
open("logs/gateway.log", "w").write(render(gw))
open("logs/orders.log", "w").write(render(orders))
open("logs/search.log", "w").write(render(search))
open("logs/accounts.log", "w").write(render(accts))
early = [r for r in pay if r[0] < 13 * H]
late = [r for r in pay if r[0] >= 13 * H]
with gzip.GzipFile("logs/payments.log.1.gz", "wb", mtime=0) as f:
    f.write(render(early).encode())
open("logs/payments.log", "w").write(render(late))
open("deploys.log", "w").write("".join(f"{ts(t)} deployed {s} {v} by ci-bot\n" for t, s, v in deploys))
EOF
cat > INCIDENTS.md <<'EOF'
# Incident log

- 2024-03-02 search v0.7.2: index shard 1 unavailable (41 failed requests)
- 2024-04-18 orders v2.3.5: inventory lookup failed (17 failed requests)
EOF
cat > README.md <<'EOF'
Request flow: gateway -> {orders, search, accounts}; orders -> payments for checkouts.
Every service logs the request id as req=<id>. Logs rotate at 13:00 UTC (rotated files
are gzipped).
EOF
