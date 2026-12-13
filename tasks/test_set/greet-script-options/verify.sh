[ -x greet.sh ] || { echo "greet.sh missing or not executable"; exit 1; }
python3 -I - <<'EOF'
import subprocess, sys
def run(*args):
    r = subprocess.run(["./greet.sh", *args], capture_output=True, text=True, timeout=10)
    return r.returncode, r.stdout, r.stderr
ok = [(["-n", "Ada"], "Hello, Ada!\n"), (["-n", "Ada Lovelace", "-c", "3"], "Hello, Ada Lovelace!\n" * 3),
      (["-c", "2", "-n", "Bo"], "Hello, Bo!\nHello, Bo!\n")]
for args, out in ok:
    rc, so, se = run(*args)
    if rc != 0 or so != out:
        sys.exit(f"greet.sh {args}: exit {rc}, stdout {so!r}; expected exit 0 and {out!r}")
for args in [[], ["-c", "2"], ["-n", "Ada", "-c", "0"], ["-n", "Ada", "-c", "two"], ["-n", "Ada", "-x"], ["-n", "Ada", "-c", "-1"]]:
    rc, so, se = run(*args)
    if rc != 2 or so != "" or not se.strip():
        sys.exit(f"greet.sh {args}: exit {rc}, stdout {so!r}, stderr {se!r}; expected exit 2, empty stdout and a usage message")
EOF
