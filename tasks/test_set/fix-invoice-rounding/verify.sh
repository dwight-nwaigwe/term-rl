python3 -I - <<'EOF'
import random, sys
from decimal import Decimal, ROUND_HALF_UP
sys.path.insert(0, "billing")
from invoice import invoice_total
def ref(lines, rate):
    s = sum((q * Decimal(p) for q, p in lines), Decimal(0))
    return f"{s + (s * Decimal(rate)).quantize(Decimal('0.01'), rounding=ROUND_HALF_UP):.2f}"
cases = [([(1, "0.10")], "0.05"), ([(3, "1.15")], "0.10"), ([(1, "2.675")], "0"), ([(7, "19.99"), (1, "0.01")], "0.0825"),
         ([(1, "1.005")], "0"), ([(2, "10.00")], "0.0625"), ([], "0.1")]
rng = random.Random(5)
for _ in range(300):
    cases.append(([(rng.randint(1, 9), f"{rng.randint(1, 9999) / 100:.2f}") for _ in range(rng.randint(1, 5))], rng.choice(["0.0825", "0.07", "0.055", "0.15"])))
for lines, rate in cases:
    got = invoice_total(lines, rate)
    if got != ref(lines, rate):
        sys.exit(f"invoice_total({lines}, {rate!r}) = {got!r}, expected {ref(lines, rate)!r}")
EOF
