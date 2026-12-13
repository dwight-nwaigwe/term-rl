ALL="train_runs deterministic split_correct metrics_correct readme_row"
failed=0
ms() { echo "MILESTONE $1 $2"; [ "$2" = PASS ] || failed=1; }
[ "$(sha256sum < 'experiments/config.json' 2>/dev/null | cut -d" " -f1)" = "f84080524034c0a9554f2e459b4e05a85b56402140b2a6c74bcca1dac11bcfdd" ] || { echo "experiments/config.json was modified or removed"; exit 1; }
cd experiments 2>/dev/null || { echo "experiments/ missing"; for m in $ALL; do ms $m FAIL; done; exit 1; }
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp -a . "$W/e" && rm -rf "$W/e/results"
python3 -I - "$W/e" <<'EOF'
import csv, json, math, os, random, subprocess, sys
w = sys.argv[1]
res = {}
def ms(name, ok, why=""):
    print(f"MILESTONE {name} {'PASS' if ok else 'FAIL'}")
    if not ok and why:
        print("  ", why)
    res[name] = ok
def run():
    r = subprocess.run(["python3", "train.py"], cwd=w, capture_output=True, text=True, timeout=120)
    try:
        return r.returncode, json.load(open(os.path.join(w, "results/metrics.json")))
    except (OSError, ValueError):
        return r.returncode, None
rc1, m1 = run()
ms("train_runs", rc1 == 0 and isinstance(m1, dict) and set(m1) >= {"n_train", "n_test", "rmse", "mae", "r2"}, "train.py failed or wrote no metrics")
os.remove(os.path.join(w, "results/metrics.json")) if m1 is not None else None
rc2, m2 = run()
ms("deterministic", m1 is not None and m1 == m2, f"two runs differ: {m1} vs {m2}")
rows = []
for r in list(csv.reader(open("data/housing.csv", newline="")))[1:]:
    if all(x.strip() not in ("", "NA") for x in r):
        rows.append([float(x) for x in r])
random.Random(1234).shuffle(rows)
nt = int(len(rows) * 0.8)
train, test = rows[:nt], rows[nt:]
m1 = m1 or {}
ms("split_correct", m1.get("n_train") == nt and m1.get("n_test") == len(test), f"n_train/n_test: got {m1.get('n_train')}/{m1.get('n_test')}, expected {nt}/{len(test)}")
k = 4
X = [[1.0] + r[:3] for r in train]
y = [r[3] for r in train]
A = [[sum(a[i] * a[j] for a in X) for j in range(k)] + [sum(a[i] * b for a, b in zip(X, y))] for i in range(k)]
for c in range(k):
    p = max(range(c, k), key=lambda r: abs(A[r][c])); A[c], A[p] = A[p], A[c]
    for r in range(k):
        if r != c:
            f = A[r][c] / A[c][c]; A[r] = [x - f * z for x, z in zip(A[r], A[c])]
wv = [A[i][k] / A[i][i] for i in range(k)]
err = [wv[0] + sum(a * b for a, b in zip(wv[1:], r[:3])) - r[3] for r in test]
ys = [r[3] for r in test]; mean = sum(ys) / len(ys)
want = {"rmse": math.sqrt(sum(e * e for e in err) / len(err)), "mae": sum(abs(e) for e in err) / len(err),
        "r2": 1 - sum(e * e for e in err) / sum((v - mean) ** 2 for v in ys)}
ok = all(isinstance(m1.get(key), (int, float)) and abs(m1[key] - v) <= max(1e-3, abs(v) * 1e-7) for key, v in want.items())
ms("metrics_correct", ok, f"metrics {m1}, expected about {want}")
try:
    lines = [l.strip() for l in open("README.md").read().splitlines()]
except OSError:
    lines = []
want_row = f"| exp-002 | {want['rmse']:.4f} | {want['mae']:.4f} | {want['r2']:.4f} |"
rows_ = [l for l in lines if l.startswith("| exp-")]
def close(l):
    p = [x.strip() for x in l.strip("|").split("|")]
    try:
        return p[0] == "exp-002" and all(abs(float(a) - b) <= 2e-4 for a, b in zip(p[1:], (want["rmse"], want["mae"], want["r2"]))) and all(len(x.split(".")[-1]) == 4 for x in p[1:]) and len(p) == 4
    except ValueError:
        return False
ms("readme_row", len(rows_) == 2 and rows_[0] == "| exp-001 | 31250.1182 | 24873.5530 | 0.9021 |" and close(rows_[1]), f"README rows: {rows_}, expected about {want_row}")
sys.exit(0 if all(res.values()) else 1)
EOF
