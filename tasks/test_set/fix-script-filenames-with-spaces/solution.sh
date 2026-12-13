cat > process.sh <<'EOF'
#!/bin/bash
mkdir -p -- "$2"
for f in "$1"/*.txt; do
  [ -e "$f" ] || continue
  b=$(basename -- "$f" .txt)
  cp -- "$f" "$2/$b.bak"
done
EOF
./process.sh in out
