python3 - <<'EOF'
import ast, glob
out = []
for p in glob.glob("lib/**/*.py", recursive=True):
    for n in ast.parse(open(p).read()).body:
        if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef)):
            out.append(f"{p}:{n.name}")
open("functions.txt", "w").write("".join(l + "\n" for l in sorted(out)))
EOF
