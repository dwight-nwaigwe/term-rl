for d in data/*/; do n=$(basename "$d"); printf '%s %s\n' "$n" "$(find "$d" -type f -printf '%s\n' | awk '{s += $1} END {print s + 0}')"; done | sort -k2,2nr > sizes.txt
