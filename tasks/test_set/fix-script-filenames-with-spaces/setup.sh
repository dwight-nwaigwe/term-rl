mkdir in
for f in "report.txt" "q1 summary.txt" "notes  (draft).txt" "-dash.txt" "star*.txt" "data.csv"; do printf 'content of %s\n' "$f" > "in/$f"; done
cat > process.sh <<'EOF'
#!/bin/bash
mkdir -p $2
for f in $(ls $1 | grep .txt); do
  cp $1/$f $2/$(basename $f .txt).bak
done
EOF
chmod +x process.sh
