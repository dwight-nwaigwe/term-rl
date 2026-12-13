cat > retry.sh <<'EOF'
#!/usr/bin/env bash
n=$1; shift
for ((i = 1; i <= n; i++)); do
  "$@"; rc=$?
  [ $rc -eq 0 ] && exit 0
  [ $i -lt $n ] && sleep 1
done
exit $rc
EOF
chmod +x retry.sh
