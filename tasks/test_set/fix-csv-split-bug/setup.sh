mkdir parser
cat > parser/loader.py <<'EOF'
def load_rows(path):
    '''Return the rows of a CSV file as a list of dicts keyed by the header.'''
    with open(path) as f:
        lines = f.read().splitlines()
    header = lines[0].split(",")
    return [dict(zip(header, line.split(","))) for line in lines[1:] if line]
EOF
cat > parser/test_loader.py <<'EOF'
import os, tempfile, unittest
from loader import load_rows


class T(unittest.TestCase):
    def load(self, text):
        fd, p = tempfile.mkstemp(suffix=".csv")
        with os.fdopen(fd, "w", newline="") as f:
            f.write(text)
        try:
            return load_rows(p)
        finally:
            os.remove(p)

    def test_simple(self):
        self.assertEqual(self.load("a,b\n1,2\n3,4\n"), [{"a": "1", "b": "2"}, {"a": "3", "b": "4"}])

    def test_quoted_comma(self):
        self.assertEqual(self.load('name,city\n"Smith, J",Paris\n'), [{"name": "Smith, J", "city": "Paris"}])


if __name__ == "__main__":
    unittest.main()
EOF
