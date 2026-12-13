python3 -I - <<'EOF'
import sys
sys.path.insert(0, "lib")
from pages import paginate
items = list(range(1, 24))
cases = [(1, 5, [1, 2, 3, 4, 5]), (2, 5, [6, 7, 8, 9, 10]), (5, 5, [21, 22, 23]), (6, 5, []),
         (1, 100, items), (23, 1, [23]), (24, 1, [])]
for page, per, want in cases:
    got = list(paginate(items, page, per))
    if got != want:
        sys.exit(f"paginate(items, {page}, {per}) = {got}, expected {want}")
if items != list(range(1, 24)):
    sys.exit("paginate modified its input")
EOF
