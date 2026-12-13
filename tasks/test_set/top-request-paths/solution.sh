awk '{split($7, a, "?"); print a[1]}' logs/access.log | sort | uniq -c | sort -rn | head -3 | awk '{print $1, $2}' > top_paths.txt
