[ -x rotate.sh ] || { echo "rotate.sh missing or not executable"; exit 1; }
python3 -I - <<'EOF'
import os, random, shutil, subprocess, sys, tempfile
def check(names, extra):
    d = tempfile.mkdtemp()
    try:
        for n in names + extra:
            open(os.path.join(d, n), "w").write("x")
        for i, n in enumerate(names):
            os.utime(os.path.join(d, n), (1700000000 + (len(names) - i) * 1000,) * 2)
        r = subprocess.run(["./rotate.sh", d], capture_output=True, text=True, timeout=30)
        if r.returncode != 0:
            sys.exit(f"rotate.sh failed: {r.stderr[-300:]}")
        want = sorted(sorted(names)[-5:] + extra)
        got = sorted(os.listdir(d))
        if got != want:
            sys.exit(f"rotate.sh on {sorted(names)} + {extra}: left {got}, expected {want}")
    finally:
        shutil.rmtree(d, True)
rng = random.Random(7)
days = [f"backup-{y}-{m:02d}-{d:02d}.tar.gz" for y in (2023, 2024) for m in (1, 9, 12) for d in (3, 17)]
check(rng.sample(days, 9), ["backup-latest.tar.gz", "notes.txt"])
check(rng.sample(days, 3), ["keep.me"])
check(days, [])
import os, random
rng = random.Random(1414)
names = sorted({(f"backup-2024-{rng.choice([2, 3]):02d}-{d:02d}.tar.gz", 1700000000 + rng.randint(0, 10**6)) for d in rng.sample(range(1, 29), 12)})
names = list({n: t for n, t in names}.items())
got = sorted(os.listdir("backups"))
want = sorted(sorted(n for n, t in names)[-5:] + ["README", "backup-notes.txt"])
if got != want:
    sys.exit(f"backups/ contains {got}, expected {want}")
EOF
