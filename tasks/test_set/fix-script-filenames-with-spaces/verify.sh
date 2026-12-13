[ -x process.sh ] || { echo "process.sh missing or not executable"; exit 1; }
python3 -I - <<'EOF'
import os, shutil, subprocess, sys, tempfile
def check(base, names, label):
    src = os.path.join(base, "in")
    dst = os.path.join(base, "out")
    want = {n[:-4] + ".bak" for n in names if n.endswith(".txt")}
    got = set(os.listdir(dst)) if os.path.isdir(dst) else set()
    if got != want:
        sys.exit(f"{label}: output dir has {sorted(got)}, expected {sorted(want)}")
    for n in names:
        if n.endswith(".txt") and open(os.path.join(dst, n[:-4] + ".bak")).read() != open(os.path.join(src, n)).read():
            sys.exit(f"{label}: copy of {n} has the wrong content")
check(".", ["report.txt", "q1 summary.txt", "notes  (draft).txt", "-dash.txt", "star*.txt", "data.csv"], "out/")
d = tempfile.mkdtemp(prefix="w s ")
names = ["a b c.txt", "tab\there.txt", "$HOME.txt", "x.txt.orig", "plain.txt"]
os.makedirs(os.path.join(d, "in"))
for n in names:
    open(os.path.join(d, "in", n), "w").write(n * 3)
r = subprocess.run(["./process.sh", os.path.join(d, "in"), os.path.join(d, "out")], capture_output=True, text=True, timeout=30)
check(d, names, "a fresh test directory")
shutil.rmtree(d, True)
EOF
