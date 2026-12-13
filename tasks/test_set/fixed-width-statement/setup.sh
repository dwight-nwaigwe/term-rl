cat > layout.txt <<'EOF'
Record types: the first character is H (header), D (detail) or T (trailer).
Detail records (positions are 1-based, inclusive):
  2-9    date, YYYYMMDD
  10-17  reference, right-aligned, space padded
  18-37  description, left-aligned, space padded
  38-48  amount in cents, right-aligned, space padded, no sign
  49     sign: '-' for a debit, space for a credit
EOF
python3 - <<'EOF'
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
out = ["H" + "ACME BANK STATEMENT 2024".ljust(48)]
out += ["D" + line(r) for r in recs]
out.append("T" + f"{len(recs):>8}".ljust(48))
open("statement.dat", "w").write("\n".join(out) + "\n")
EOF
