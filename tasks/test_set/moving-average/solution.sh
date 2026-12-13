python3 - <<'EOF'
rows = [l.split(",") for l in open("prices.csv").read().splitlines()[1:]]
with open("ma7.csv", "w") as f:
    f.write("date,ma7\n")
    for i in range(6, len(rows)):
        f.write(f"{rows[i][0]},{sum(float(r[1]) for r in rows[i - 6:i + 1]) / 7:.3f}\n")
EOF
