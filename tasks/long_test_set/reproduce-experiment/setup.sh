mkdir -p experiments/data && cd experiments
python3 - <<'EOF'
import random
rng = random.Random(7171)
rows = []
for i in range(260):
    sqft = rng.randint(500, 3500)
    rooms = rng.randint(1, 6)
    age = rng.randint(0, 80)
    price = 50000 + 120 * sqft + 15000 * rooms - 900 * age + rng.gauss(0, 25000)
    r = [str(sqft), str(rooms), str(age), f"{price:.0f}"]
    if i % 23 == 5:
        r[rng.randint(0, 3)] = rng.choice(["NA", ""])
    rows.append(r)
open("data/housing.csv", "w").write("sqft,rooms,age,price\n" + "".join(",".join(r) + "\n" for r in rows))
EOF
printf '{"data": "data/housing.csv", "seed": 1234, "train_fraction": 0.8}\n' > config.json
cat > train.py <<'PYEOF'
"""Train a linear model on data/housing.csv and write results/metrics.json. Run from experiments/."""
import csv
import json
import math
import os
import random


def load(path):
    with open(path, newline="") as f:
        r = csv.reader(f)
        next(r)
        return [[float(x) for x in row] for row in r]


def split(rows, frac):
    random.shuffle(rows)
    n_train = int(len(rows) * frac)
    return rows[:n_train], rows[n_train - 50:]


def solve(a, b):
    n = len(a)
    m = [row[:] + [b[i]] for i, row in enumerate(a)]
    for c in range(n):
        p = max(range(c, n), key=lambda r: abs(m[r][c]))
        m[c], m[p] = m[p], m[c]
        for r in range(n):
            if r != c:
                f = m[r][c] / m[c][c]
                m[r] = [x - f * y for x, y in zip(m[r], m[c])]
    return [m[i][n] / m[i][i] for i in range(n)]


def fit(rows):
    x = [[1.0] + r[:-1] for r in rows]
    y = [r[-1] for r in rows]
    k = len(x[0])
    xtx = [[sum(xi[i] * xi[j] for xi in x) for j in range(k)] for i in range(k)]
    xty = [sum(xi[i] * yi for xi, yi in zip(x, y)) for i in range(k)]
    return solve(xtx, xty)


def predict(w, r):
    return w[0] + sum(a * b for a, b in zip(w[1:], r[:-1]))


def main():
    cfg = json.load(open("config.json"))
    rows = load(cfg["data"])
    train, test = split(rows, cfg["train_fraction"])
    w = fit(train)
    err = [predict(w, r) - r[-1] for r in test]
    ys = [r[-1] for r in test]
    mean = sum(ys) / len(ys)
    metrics = {
        "n_train": len(train),
        "n_test": len(test),
        "rmse": round(sum(abs(e) for e in err) / len(err), 4),
        "mae": round(sum(abs(e) for e in err) / len(err), 4),
        "r2": round(1 - sum(e * e for e in err) / sum((v - mean) ** 2 for v in ys), 4),
    }
    os.makedirs("results", exist_ok=True)
    json.dump(metrics, open("results/metrics.json", "w"), indent=2)
    print(metrics)


if __name__ == "__main__":
    main()
PYEOF
cat > README.md <<'MDEOF'
# Housing price experiment

Protocol (exp-002):
1. Load data/housing.csv. Drop every row that has a missing value (empty or NA).
2. Shuffle the remaining rows, in file order, with `random.Random(seed).shuffle(rows)`
   using the seed from config.json.
3. The first floor(train_fraction * n) shuffled rows are the training set, the rest the
   test set. The two sets must not overlap.
4. Fit ordinary least squares with an intercept on sqft, rooms and age to predict price.
5. Report on the test set: n_train, n_test, rmse (root mean squared error), mae (mean
   absolute error) and r2, each metric rounded to 4 decimals.

## Results

| experiment | rmse | mae | r2 |
|---|---|---|---|
| exp-001 | 31250.1182 | 24873.5530 | 0.9021 |
MDEOF
