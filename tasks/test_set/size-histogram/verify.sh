[ "$(sha256sum < 'responses.log' 2>/dev/null | cut -d" " -f1)" = "aeffb307a189759d9688690483327f48646a588633e037c6f482d47331f1e436" ] || { echo "responses.log was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
c = [0, 0, 0, 0]
for l in open("responses.log"):
    s = int(l.split()[-1])
    c[0 if s < 1024 else 1 if s < 10240 else 2 if s < 102400 else 3] += 1
want = [f"<1KB {c[0]}", f"1KB-10KB {c[1]}", f"10KB-100KB {c[2]}", f">=100KB {c[3]}"]
try:
    got = [" ".join(l.split()) for l in open("histogram.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("histogram.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
