python3 - <<'EOF'
import random
from datetime import date, timedelta
rng = random.Random(3232)
d, p, rows = date(2024, 1, 2), 100.0, []
while len(rows) < 60:
    if d.weekday() < 5:
        p = max(1, p + rng.uniform(-3, 3))
        rows.append(f"{d.isoformat()},{p:.2f}")
    d += timedelta(days=1)
open("prices.csv", "w").write("date,close\n" + "\n".join(rows) + "\n")
EOF
