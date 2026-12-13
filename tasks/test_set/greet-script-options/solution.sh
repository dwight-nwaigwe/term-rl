cat > greet.sh <<'EOF'
#!/usr/bin/env bash
usage() { echo "usage: greet.sh -n NAME [-c COUNT]" >&2; exit 2; }
name="" count=1
while getopts ":n:c:" opt; do
  case $opt in
    n) name=$OPTARG ;;
    c) count=$OPTARG ;;
    *) usage ;;
  esac
done
[ -n "$name" ] || usage
[[ $count =~ ^[0-9]+$ ]] && [ "$count" -gt 0 ] || usage
for ((i = 0; i < count; i++)); do echo "Hello, $name!"; done
EOF
chmod +x greet.sh
