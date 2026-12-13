awk '{ if ($2 in last && $1 - last[$2] <= 1800) dur[$2] += $1 - last[$2]; else sess[$2]++; last[$2] = $1 } END {for (u in sess) print u, sess[u], dur[u] + 0}' clicks.log | sort > sessions.txt
