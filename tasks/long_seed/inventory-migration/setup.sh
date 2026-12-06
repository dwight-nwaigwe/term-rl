set -e
mkdir -p inventory/migrations inventory/scripts inventory/docs inventory/config inventory/out
cd inventory

cat > migrations/001_init.sql <<'EOF'
CREATE TABLE items (
    id   INTEGER PRIMARY KEY,
    sku  TEXT NOT NULL,
    name TEXT NOT NULL,
    qty  INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE schema_version (version INTEGER NOT NULL);
INSERT INTO schema_version VALUES (1);
EOF
cat > migrations/002_add_warehouse.sql <<'EOF'
ALTER TABLE items ADD COLUMN warehouse TEXT NOT NULL DEFAULT 'PHX';
UPDATE schema_version SET version = 2;
EOF
cat > migrations/003_unique_sku.sql <<'EOF'
-- One row per SKU (see docs/DATA_POLICY.md), and clearer column naming.
ALTER TABLE items RENAME COLUMN qty TO quantity;
CREATE UNIQUE INDEX idx_items_sku ON items(sku);
UPDATE schema_version SET version = 3;
EOF

cat > scripts/migrate.py <<'EOF'
"""Apply pending migrations in migrations/ to the database named in config/app.ini."""
import configparser
import re
import sqlite3
import sys
from pathlib import Path

cfg = configparser.ConfigParser()
cfg.read("config/app.ini")
conn = sqlite3.connect(cfg["db"]["path"], isolation_level=None)
current = conn.execute("SELECT version FROM schema_version").fetchone()[0]
pending = sorted(p for p in Path("migrations").glob("*.sql") if int(re.match(r"\d+", p.name).group()) > current)
if not pending:
    print(f"Database is at version {current}; nothing to do.")
for p in pending:
    print(f"Applying {p.name} ...")
    try:
        conn.execute("BEGIN")
        for stmt in p.read_text().split(";"):
            body = "\n".join(l for l in stmt.splitlines() if not l.strip().startswith("--")).strip()
            if body:
                conn.execute(body)
        conn.execute("COMMIT")
    except sqlite3.Error as e:
        conn.execute("ROLLBACK")
        sys.exit(f"Migration {p.name} failed and was rolled back: {e}")
print("Done.")
EOF

cat > scripts/low_stock.py <<'EOF'
"""Write items below the low-stock threshold to out/low_stock.txt (sku<TAB>name<TAB>quantity)."""
import configparser
import sqlite3
from pathlib import Path

cfg = configparser.ConfigParser()
cfg.read("config/app.ini")
threshold = cfg.getint("reports", "low_stock_threshold")
conn = sqlite3.connect(cfg["db"]["path"])
rows = conn.execute("SELECT sku, name, qty FROM items WHERE qty < ? ORDER BY sku", (threshold,)).fetchall()
Path("out").mkdir(exist_ok=True)
with open("out/low_stock.txt", "w") as f:
    for sku, name, qty in rows:
        f.write(f"{sku}\t{name}\t{qty}\n")
print(f"{len(rows)} items below {threshold}")
EOF

cat > config/app.ini <<'EOF'
[db]
path = inventory.db

[reports]
; items with fewer than this many units are reported
low_stock_threshold = 25
EOF

cat > docs/DATA_POLICY.md <<'EOF'
# Inventory data policy

## SKUs
SKUs are case-insensitive. They are stored trimmed (no leading or trailing
whitespace) and in upper case, e.g. `KB-0042`.

## Duplicate items
Two rows are duplicates when their SKUs are equal after normalisation. Duplicates
are merged into the row with the **lowest id**:

* `quantity`: the sum of the quantities of all the duplicate rows
* `name`: the name of the row with the lowest id
* `warehouse`: unchanged if all duplicates are in the same warehouse, otherwise `MULTI`

The other rows are deleted.
EOF

python3 - <<'EOF'
import random, sqlite3
from pathlib import Path
rng = random.Random(11)
conn = sqlite3.connect("inventory.db")
for f in ["001_init.sql", "002_add_warehouse.sql"]:
    conn.executescript(Path("migrations", f).read_text())
names = ["USB-C cable", "HDMI adapter", "Keyboard", "Mouse", "Monitor arm", "Laptop stand", "Webcam",
         "Headset", "Docking station", "Power strip", "Ethernet cable", "SSD 1TB", "Desk lamp", "Mouse pad"]
whs = ["PHX", "TUS", "FLG"]
items = []
for i in range(110):
    prefix = rng.choice(["KB", "CB", "AD", "MN", "AC"])
    items.append([f"{prefix}-{i * 7 + 13:04d}", rng.choice(names), rng.randint(0, 80), rng.choice(whs)])
base = list(items)
for k in range(9):        # exact duplicates
    sku, name, _, _ = rng.choice(base)
    items.append([sku, name, rng.randint(0, 40), rng.choice(whs)])
for k in range(7):        # duplicates that only match after normalisation
    sku, name, _, wh = rng.choice(base)
    variant = rng.choice([sku.lower(), sku + " ", " " + sku, sku.lower() + "  "])
    items.append([variant, name + " (old)", rng.randint(0, 40), wh if rng.random() < 0.5 else rng.choice(whs)])
rng.shuffle(items)
conn.executemany("INSERT INTO items (sku, name, qty, warehouse) VALUES (?, ?, ?, ?)", items)
conn.commit()
EOF
