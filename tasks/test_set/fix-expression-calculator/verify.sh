grep -qE '\b(eval|exec)\(' calc/evaluate.py && { echo "evaluate.py uses eval/exec"; exit 1; }
python3 -I - <<'EOF'
import random, sys
sys.path.insert(0, "calc")
from evaluate import evaluate
fixed = {"2 + 3 * 4": 14, "10 - 4 - 3": 3, "100 / 10 / 5": 2.0, "-(2 + 3) * 4": -20, "2 * -3": -6, "-2 - -3": 1,
         "(1 + 2) * (3 + 4)": 21, "8 / 4 * 2": 4.0, "7": 7, "--5": 5, "2 * (3 - (4 - 5)) / 8": 1.0, "1 - 2 + 3": 2}
def gen(rng, d):
    if d == 0 or rng.random() < 0.3:
        return str(rng.randint(1, 9))
    r = rng.random()
    if r < 0.15:
        return "-" + gen(rng, d - 1)
    if r < 0.3:
        return "(" + gen(rng, d - 1) + ")"
    return gen(rng, d - 1) + " " + rng.choice("+-*/") + " " + gen(rng, d - 1)
rng = random.Random(4)
cases = dict(fixed)
while len(cases) < 400:
    e = gen(rng, 4)
    try:
        cases[e] = eval(e)
    except ZeroDivisionError:
        pass
for e, want in cases.items():
    try:
        got = evaluate(e)
    except Exception as ex:
        sys.exit(f"evaluate({e!r}) raised {ex!r}")
    if abs(got - want) > 1e-9:
        sys.exit(f"evaluate({e!r}) = {got}, expected {want}")
EOF
