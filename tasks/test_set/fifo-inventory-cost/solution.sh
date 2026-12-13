python3 - <<'EOF'
from collections import deque
from decimal import Decimal
lots, cogs = deque(), Decimal(0)
for l in open("ledger.csv").read().splitlines()[1:]:
    d, t, q, c = l.split(",")
    q = int(q)
    if t == "buy":
        lots.append([q, Decimal(c)])
    else:
        while q:
            take = min(q, lots[0][0])
            cogs += take * lots[0][1]
            lots[0][0] -= take; q -= take
            if not lots[0][0]:
                lots.popleft()
rem = sum(q * c for q, c in lots)
open("fifo.txt", "w").write(f"cogs {cogs:.2f}\nremaining {rem:.2f}\n")
EOF
