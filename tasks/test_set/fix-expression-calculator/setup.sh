mkdir calc
cat > calc/evaluate.py <<'EOF'
import re


def tokenize(s):
    return re.findall(r"\d+|[-+*/()]", s)


def evaluate(s):
    tokens = tokenize(s)
    pos = 0

    def parse_expr():
        nonlocal pos
        left = parse_atom()
        while pos < len(tokens) and tokens[pos] in "+-*/":
            op = tokens[pos]; pos += 1
            right = parse_expr()
            left = {"+": left + right, "-": left - right, "*": left * right, "/": left / right}[op]
        return left

    def parse_atom():
        nonlocal pos
        tok = tokens[pos]; pos += 1
        if tok == "(":
            v = parse_expr(); pos += 1
            return v
        return int(tok)

    return parse_expr()
EOF
