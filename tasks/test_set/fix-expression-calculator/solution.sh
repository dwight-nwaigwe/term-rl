cat > calc/evaluate.py <<'EOF'
import re


def tokenize(s):
    return re.findall(r"\d+|[-+*/()]", s)


def evaluate(s):
    tokens = tokenize(s)
    pos = 0

    def peek():
        return tokens[pos] if pos < len(tokens) else None

    def parse_expr():
        nonlocal pos
        left = parse_term()
        while peek() in ("+", "-"):
            op = tokens[pos]; pos += 1
            right = parse_term()
            left = left + right if op == "+" else left - right
        return left

    def parse_term():
        nonlocal pos
        left = parse_factor()
        while peek() in ("*", "/"):
            op = tokens[pos]; pos += 1
            right = parse_factor()
            left = left * right if op == "*" else left / right
        return left

    def parse_factor():
        nonlocal pos
        tok = tokens[pos]; pos += 1
        if tok == "-":
            return -parse_factor()
        if tok == "(":
            v = parse_expr(); pos += 1
            return v
        return int(tok)

    return parse_expr()
EOF
