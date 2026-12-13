python3 -I - <<'EOF'
import sys
sys.path.insert(0, "tags")
from tagging import add_tag
if add_tag("A") != ["a"] or add_tag(" b ") != ["b"]:
    sys.exit("calls without a list share state")
mine = ["x"]
r = add_tag("Y", mine)
if r is not mine or mine != ["x", "y"]:
    sys.exit("passing a list should append to it and return it")
if add_tag("x", mine) != ["x", "y"]:
    sys.exit("duplicates should not be added")
if add_tag("c") != ["c"]:
    sys.exit("calls without a list share state")
EOF
