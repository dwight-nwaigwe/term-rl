mkdir -p out
awk -F, 'NR == 1 {h = $0; next} {f = "out/" substr($1, 1, 7) ".csv"; if (!(f in seen)) {print h > f; seen[f] = 1} print > f}' events.csv
