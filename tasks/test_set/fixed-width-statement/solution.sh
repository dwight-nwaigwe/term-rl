python3 - <<'EOF'
import csv
with open("statement.csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["date", "reference", "description", "amount"])
    for l in open("statement.dat"):
        l = l.rstrip("\n")
        if not l.startswith("D"):
            continue
        d, ref, desc, cents, sign = l[1:9], l[9:17], l[17:37], int(l[37:48]), l[48:49]
        amt = f"{'-' if sign == '-' else ''}{cents // 100}.{cents % 100:02d}"
        w.writerow([f"{d[:4]}-{d[4:6]}-{d[6:]}", ref.strip(), desc.strip(), amt])
EOF
