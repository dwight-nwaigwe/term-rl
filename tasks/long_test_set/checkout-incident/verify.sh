ALL="first_error root_cause bad_deploy error_counts incident_log"
failed=0
ms() { echo "MILESTONE $1 $2"; [ "$2" = PASS ] || failed=1; }
cd incident 2>/dev/null || { echo "incident/ missing"; for m in $ALL; do ms $m FAIL; done; exit 1; }
python3 -I - <<'EOF'
import csv, json, sys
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
res = {}
def ms(name, ok, why=""):
    print(f"MILESTONE {name} {'PASS' if ok else 'FAIL'}")
    if not ok and why:
        print("  ", why)
    res[name] = ok
try:
    rep = json.load(open("report.json"))
    if not isinstance(rep, dict):
        rep = {}
except (OSError, ValueError):
    rep = {}
ms("first_error", rep.get("first_error") == ts(first[0]) and rep.get("request_id") == first[1],
   f"first_error/request_id: got {rep.get('first_error')!r} {rep.get('request_id')!r}")
ms("root_cause", rep.get("root_service") == "payments" and str(rep.get("root_error", "")).strip() == ROOT_ERR,
   f"root_service/root_error: got {rep.get('root_service')!r} {rep.get('root_error')!r}")
ms("bad_deploy", rep.get("bad_deploy") == "payments v3.1.0", f"bad_deploy: got {rep.get('bad_deploy')!r}")
want = [["upstream", "count"]] + [[u, str(n)] for u, n in sorted(truth_errors.items())]
try:
    got = [[c.strip() for c in r] for r in csv.reader(open("out/errors_by_upstream.csv", newline="")) if r]
except OSError:
    got = None
ms("error_counts", got == want, f"errors_by_upstream.csv: got {got}")
try:
    md = [l.rstrip() for l in open("INCIDENTS.md").read().splitlines()]
except OSError:
    md = []
entry = f"- 2024-05-14 payments v3.1.0: {ROOT_ERR} ({sum(truth_errors.values())} failed requests)"
keep = ["# Incident log", "- 2024-03-02 search v0.7.2: index shard 1 unavailable (41 failed requests)",
        "- 2024-04-18 orders v2.3.5: inventory lookup failed (17 failed requests)"]
nonblank = [l for l in md if l.strip()]
ms("incident_log", nonblank[:3] == keep and nonblank[3:] == [entry], f"INCIDENTS.md should end with {entry!r}")
sys.exit(0 if all(res.values()) else 1)
EOF
