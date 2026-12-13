python3 -I - <<'EOF'
import sys
sys.path.insert(0, "roman")
from convert import to_roman
def ref(n):
    out = ""
    for v, s in [(1000, "M"), (900, "CM"), (500, "D"), (400, "CD"), (100, "C"), (90, "XC"), (50, "L"), (40, "XL"), (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")]:
        while n >= v:
            out += s; n -= v
    return out
for n in range(1, 4000):
    if to_roman(n) != ref(n):
        sys.exit(f"to_roman({n}) = {to_roman(n)!r}, expected {ref(n)!r}")
EOF
