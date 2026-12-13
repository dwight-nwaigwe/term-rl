cat > billing/invoice.py <<'EOF'
from decimal import Decimal, ROUND_HALF_UP


def invoice_total(lines, tax_rate):
    subtotal = sum((q * Decimal(p) for q, p in lines), Decimal(0))
    tax = (subtotal * Decimal(tax_rate)).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
    return f"{subtotal + tax:.2f}"
EOF
