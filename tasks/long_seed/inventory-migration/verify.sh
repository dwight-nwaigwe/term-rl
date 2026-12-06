# Milestones are all checked and printed; exit 0 only if every one passes.
ALL="migration_applied skus_clean merge_correct merged_ids report_correct"
failed=0
ms() { echo "MILESTONE $1 $2"; [ "$2" = PASS ] || failed=1; }
cd inventory 2>/dev/null || { echo "inventory/ missing"; for m in $ALL; do ms $m FAIL; done; exit 1; }
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# Rebuild the original database privately, to compute the expected end state independently.
mkdir -p "$W/orig/migrations"
cat > "$W/orig/migrations/001_init.sql" <<'EOF'
CREATE TABLE items (
    id   INTEGER PRIMARY KEY,
    sku  TEXT NOT NULL,
    name TEXT NOT NULL,
    qty  INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE schema_version (version INTEGER NOT NULL);
INSERT INTO schema_version VALUES (1);
EOF
cat > "$W/orig/migrations/002_add_warehouse.sql" <<'EOF'
ALTER TABLE items ADD COLUMN warehouse TEXT NOT NULL DEFAULT 'PHX';
UPDATE schema_version SET version = 2;
EOF
cat > "$W/orig/migrations/003_unique_sku.sql" <<'EOF'
-- One row per SKU (see docs/DATA_POLICY.md), and clearer column naming.
ALTER TABLE items RENAME COLUMN qty TO quantity;
CREATE UNIQUE INDEX idx_items_sku ON items(sku);
UPDATE schema_version SET version = 3;
EOF
(cd "$W/orig" && python3 -I - <<'EOF'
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
) || { echo "verifier error"; exit 2; }

python3 -I - "$PWD" "$W/orig/inventory.db" "$W/results" <<'EOF'
import hashlib, json, sqlite3, subprocess, shutil, sys, tempfile
from collections import defaultdict
from pathlib import Path

repo, orig_db, out = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
res = {}
MIG = {'001_init.sql': '874d35f1b55f80fdb8828c4cd778c1f5b800967b6e497d4ad56898d80b142a2a', '002_add_warehouse.sql': '047cbc41be690e2d3fe0753cec28e4764fcbc11dbe7425b268a2e0f927a0334e', '003_unique_sku.sql': '3d8a42a52fa1bb0ec6691cd4af2e402d10eb93f1eb88175d3f96e309f051d4c2'}

def note(msg):
    print(msg)

# Expected end state, from the original rows and the policy.
rows = sqlite3.connect(orig_db).execute("SELECT id, sku, name, qty, warehouse FROM items ORDER BY id").fetchall()
groups = defaultdict(list)
for r in rows:
    groups[r[1].strip().upper()].append(r)
want_rows, want_removed = [], []
for sku, rs in groups.items():
    keep = rs[0]
    wh = keep[4] if len({r[4] for r in rs}) == 1 else "MULTI"
    want_rows.append((keep[0], sku, keep[2], sum(r[3] for r in rs), wh))
    want_removed += [r[0] for r in rs[1:]]
want_rows.sort()
want_removed.sort()
want_report = [f"{sku}\t{name}\t{q}" for _, sku, name, q, _ in sorted(want_rows, key=lambda r: r[1]) if q < 25]

db = repo / "inventory.db"
try:
    conn = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
    version = conn.execute("SELECT version FROM schema_version").fetchone()[0]
    cols = [c[1] for c in conn.execute("PRAGMA table_info(items)")]
    idx = conn.execute("SELECT sql FROM sqlite_master WHERE type='index' AND name='idx_items_sku'").fetchone()
except sqlite3.Error as e:
    note(f"cannot read inventory.db: {e}")
    conn, version, cols, idx = None, None, [], None

# 1. migration applied, migration files untouched
mig_ok = all(
    (repo / "migrations" / n).is_file() and hashlib.sha256((repo / "migrations" / n).read_bytes()).hexdigest() == h
    for n, h in MIG.items()
) and sorted(p.name for p in (repo / "migrations").glob("*.sql")) == sorted(MIG)
if not mig_ok:
    note("migrations/ was modified")
applied = version == 3 and "quantity" in cols and "qty" not in cols and idx is not None and "UNIQUE" in (idx[0] or "").upper()
if not applied:
    note(f"migration 003 not applied (version={version}, columns={cols}, unique index={'yes' if idx else 'no'})")
res["migration_applied"] = mig_ok and applied

# 2/3. data cleaned and merged per policy
qcol = "quantity" if "quantity" in cols else "qty"
got_rows = []
if conn is not None and qcol in cols:
    got_rows = sorted(conn.execute(f"SELECT id, sku, name, {qcol}, warehouse FROM items").fetchall())
skus = [r[1] for r in got_rows]
res["skus_clean"] = bool(got_rows) and all(s == s.strip().upper() for s in skus) and len(set(skus)) == len(skus)
if not res["skus_clean"]:
    note("SKUs are not all normalised and unique")
res["merge_correct"] = got_rows == want_rows
if not res["merge_correct"]:
    bad = sorted(set(got_rows) ^ set(want_rows))[:4]
    note(f"items table does not match the policy (e.g. {bad})")

# 4. removed ids
p = repo / "out/merged_ids.txt"
got_ids = [l.strip() for l in p.read_text().splitlines() if l.strip()] if p.is_file() else None
res["merged_ids"] = got_ids == [str(i) for i in want_removed]
if not res["merged_ids"]:
    note("out/merged_ids.txt missing or wrong")

# 5. low_stock.py works on the migrated db (run on a copy) and out/low_stock.txt is current
ok = False
with tempfile.TemporaryDirectory() as t:
    t = Path(t)
    for d in ["scripts", "config"]:
        shutil.copytree(repo / d, t / d)
    if db.is_file():
        shutil.copy(db, t / "inventory.db")
    try:
        r = subprocess.run([sys.executable, "scripts/low_stock.py"], cwd=t, capture_output=True, text=True, timeout=60)
        fresh = (t / "out/low_stock.txt").read_text().splitlines() if (t / "out/low_stock.txt").is_file() else None
    except subprocess.TimeoutExpired:
        r, fresh = None, None
    cur = repo / "out/low_stock.txt"
    current = cur.read_text().splitlines() if cur.is_file() else None
    ok = r is not None and r.returncode == 0 and "qty" not in cols and fresh == want_report and current == want_report
    if not ok:
        note("scripts/low_stock.py fails on the migrated database, or out/low_stock.txt is wrong or stale")
res["report_correct"] = ok
out.write_text(json.dumps(res))
EOF

for m in $ALL; do
  python3 -I -c "import json,sys; sys.exit(0 if json.load(open('$W/results')).get('$m') else 1)" 2>/dev/null && ms $m PASS || ms $m FAIL
done
exit $failed
