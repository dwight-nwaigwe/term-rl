{ head -1 updates.csv; tail -n +2 updates.csv | sort -t, -k1,1 -k3,3r | awk -F, '!seen[$1]++'; } > latest.csv
