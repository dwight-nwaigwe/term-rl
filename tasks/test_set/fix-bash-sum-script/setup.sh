cat > sum.sh <<'EOF'
#!/bin/bash
total=0
while read n; do
  [ -z "$n" ] && continue
  total=$((total + n))
done < "$1"
echo $total
EOF
chmod +x sum.sh
