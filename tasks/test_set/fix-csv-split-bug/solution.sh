cat > parser/loader.py <<'EOF'
import csv


def load_rows(path):
    '''Return the rows of a CSV file as a list of dicts keyed by the header.'''
    with open(path, newline="") as f:
        return [dict(r) for r in csv.DictReader(f)]
EOF
