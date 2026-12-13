mkdir calc && cd calc
git init -q -b main
git config user.name "Dev" && git config user.email "dev@example.com"
cat > check.sh <<'EOF'
#!/bin/sh
out=$(python3 calc.py 2 3)
[ "$out" = "5" ]
EOF
chmod +x check.sh
printf 'import sys\na, b = map(int, sys.argv[1:3])\nprint(a + b)\n' > calc.py
git add . && git commit -qm "Initial calculator"
for i in $(seq 1 24); do
  echo "# note $i" >> NOTES.md
  if [ "$i" = 15 ]; then
    printf 'import sys\na, b = map(int, sys.argv[1:3])\nprint(a + b + (1 if a > 1 else 0))\n' > calc.py
    git add . && git commit -qm "Tweak rounding in addition"
  else
    git add . && git commit -qm "Update notes ($i)"
  fi
done
