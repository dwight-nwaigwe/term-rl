[ "$(sha256sum < 'statement.dat' 2>/dev/null | cut -d" " -f1)" = "78cfdf8f75b738d2abbb2ef55d0732314dc1d9a177b06d72f635249c860b6769" ] || { echo "statement.dat was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import csv, sys
import random
rng = random.Random(4040)
recs = []
for i in range(40):
    cents = rng.randint(1, 500000)
    neg = rng.random() < 0.45
    recs.append((f"2024{rng.randint(1, 12):02d}{rng.randint(1, 28):02d}", f"{100000 + i}",
                 rng.choice(["COFFEE SHOP", "PAYROLL ACME", "RENT", "ATM WITHDRAWAL", "REFUND, STORE #12"]), cents, neg))
def line(r):
    d, ref, desc, cents, neg = r
    return f"{d}{ref:>8}{desc:<20}{cents:>11}{'-' if neg else ' '}"
want = [["date", "reference", "description", "amount"]]
for d, ref, desc, cents, neg in recs:
    want.append([f"{d[:4]}-{d[4:6]}-{d[6:]}", ref, desc, f"{'-' if neg else ''}{cents // 100}.{cents % 100:02d}"])
try:
    got = [r for r in csv.reader(open("statement.csv", newline="")) if r]
except OSError:
    sys.exit("statement.csv missing")
if got != want:
    bad = next((i for i, (a, b) in enumerate(zip(got, want)) if a != b), min(len(got), len(want)))
    sys.exit(f"row {bad + 1}: expected {want[bad] if bad < len(want) else None}, got {got[bad] if bad < len(got) else None}")
EOF
