ALL="archive_created archive_contents retention backup_log rerun_works"
failed=0
ms() { echo "MILESTONE $1 $2"; [ "$2" = PASS ] || failed=1; }
python3 -I - <<'EOF'
import os, shutil, subprocess, sys, tarfile, tempfile
import os, random
rng = random.Random(6161)
files = {}
for p in ["data/db/main.sqlite", "data/uploads/a.png", "data/uploads/b.png", "data/uploads/2024/c.pdf",
          "data/config/app.json", "data/cache/thumbs/a_small.png", "data/cache/session.bin",
          "data/uploads/cache/user_cache_note.txt", "data/tmp_upload.tmp", "data/uploads/partial.tmp",
          "data/notes.tmpl", "data/.hidden_settings"]:
    files["app/" + p] = bytes(rng.randint(0, 255) for _ in range(rng.randint(50, 4000)))
def expected_members():
    out = []
    for p in files:
        rel = p[len("app/"):]
        parts = rel.split("/")
        if "cache" in parts[:-1] or rel.endswith(".tmp"):
            continue
        out.append(rel)
    return sorted(out)
want = expected_members()
res = {}
def ms(name, ok, why=""):
    print(f"MILESTONE {name} {'PASS' if ok else 'FAIL'}")
    if not ok and why:
        print("  ", why)
    res[name] = ok
def members(path):
    try:
        with tarfile.open(path) as t:
            return sorted(m.name.lstrip("./") for m in t.getmembers() if m.isfile()), t
    except Exception:
        return None, None
arch = "backups/app-2024-06-30.tar.gz"
got, _ = members(arch)
ms("archive_created", got is not None, f"{arch} missing or not a valid tar.gz")
ok = False
if got is not None:
    with tarfile.open(arch) as t:
        ok = got == want and all(t.extractfile(m).read() == files["app/" + m.name.lstrip("./")] for m in t.getmembers() if m.isfile())
ms("archive_contents", ok, f"archive files: {got}, expected {want}")
left = sorted(os.listdir("backups")) if os.path.isdir("backups") else []
want_left = sorted(["README.txt", "app-manual-export.tar.gz"] + [f"app-2024-06-{d}.tar.gz" for d in (24, 25, 26, 27, 29, 30)] + ["app-2024-06-21.tar.gz"])
ms("retention", left == want_left, f"backups/ contains {left}, expected {want_left}")
try:
    log = [l.strip() for l in open("ops/backup.log").read().splitlines() if l.strip()]
except OSError:
    log = []
ms("backup_log", bool(log) and log[-1].split() == ["2024-06-30", "ok", str(len(want))], f"last line of ops/backup.log: {log[-1:]}")
# rerun in a fresh copy, from another directory, with a new date and fresh data
w = tempfile.mkdtemp()
ok, why = False, ""
try:
    for d in ("ops", "app", "backups"):
        if os.path.isdir(d):
            shutil.copytree(d, os.path.join(w, d), symlinks=True)
    open(os.path.join(w, "app/data/uploads/new.txt"), "w").write("new")
    os.makedirs(os.path.join(w, "app/data/db/cache"), exist_ok=True)
    open(os.path.join(w, "app/data/db/cache/x"), "w").write("x")
    r = subprocess.run(["bash", os.path.join(w, "ops/backup.sh")], cwd="/", env={**os.environ, "BACKUP_DATE": "2024-07-01"},
                       capture_output=True, text=True, timeout=60)
    names, _ = members(os.path.join(w, "backups/app-2024-07-01.tar.gz"))
    left2 = sorted(os.listdir(os.path.join(w, "backups")))
    want2 = sorted(["README.txt", "app-manual-export.tar.gz"] + [f"app-2024-06-{d}.tar.gz" for d in (24, 25, 26, 27, 29, 30)] + ["app-2024-07-01.tar.gz"])
    log2 = open(os.path.join(w, "ops/backup.log")).read().split("\n")
    log2 = [l for l in log2 if l.strip()]
    ok = (r.returncode == 0 and names == sorted(want + ["data/uploads/new.txt"]) and left2 == want2
          and log2[-1].split() == ["2024-07-01", "ok", str(len(want) + 1)])
    why = f"rc={r.returncode} {r.stderr[-200:]} archive={names} backups={left2}"
except Exception as e:
    why = repr(e)
finally:
    shutil.rmtree(w, True)
ms("rerun_works", ok, why)
sys.exit(0 if all(res.values()) else 1)
EOF
