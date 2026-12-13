cat > sum.sh <<'EOF'
#!/bin/bash
total=0
while IFS= read -r n || [ -n "$n" ]; do
  n=$(printf '%s' "$n" | tr -d ' \t\r')
  [ -z "$n" ] && continue
  sign=1
  if [ "${n:0:1}" = "-" ]; then sign=-1; n=${n:1}; elif [ "${n:0:1}" = "+" ]; then n=${n:1}; fi
  total=$((total + sign * 10#$n))
done < "$1"
echo $total
EOF
