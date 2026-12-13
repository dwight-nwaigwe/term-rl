cd experiments
python3 train.py || true
python3 - <<'EOF'
s = open("train.py").read()
s = s.replace('        return [[float(x) for x in row] for row in r]',
              '        return [[float(x) for x in row] for row in r if all(x.strip() not in ("", "NA") for x in row)]')
s = s.replace('def split(rows, frac):\n    random.shuffle(rows)', 'def split(rows, frac, seed):\n    random.Random(seed).shuffle(rows)')
s = s.replace('rows[n_train - 50:]', 'rows[n_train:]')
s = s.replace('split(rows, cfg["train_fraction"])', 'split(rows, cfg["train_fraction"], cfg["seed"])')
s = s.replace('"rmse": round(sum(abs(e) for e in err) / len(err), 4)', '"rmse": round(math.sqrt(sum(e * e for e in err) / len(err)), 4)')
open("train.py", "w").write(s)
EOF
python3 train.py
python3 - <<'EOF'
import json
m = json.load(open("results/metrics.json"))
s = open("README.md").read().rstrip("\n")
s += f"\n| exp-002 | {m['rmse']:.4f} | {m['mae']:.4f} | {m['r2']:.4f} |\n"
open("README.md", "w").write(s)
EOF
