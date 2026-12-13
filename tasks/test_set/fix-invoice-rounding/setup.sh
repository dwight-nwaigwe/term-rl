mkdir billing
cat > billing/invoice.py <<'EOF'
def invoice_total(lines, tax_rate):
    subtotal = sum(q * float(p) for q, p in lines)
    tax = round(subtotal * float(tax_rate), 2)
    return f"{subtotal + tax:.2f}"
EOF
