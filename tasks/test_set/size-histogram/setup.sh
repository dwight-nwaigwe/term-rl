python3 - <<'EOF'
import random
rng = random.Random(3333)
sizes = [rng.choice([rng.randint(0, 1023), rng.randint(1024, 10239), rng.randint(10240, 60000)]) for _ in range(500)]
sizes += [1023, 1024, 10239, 10240, 102399, 0]
open("responses.log", "w").write("".join(f"GET /f/{i} 200 {s}\n" for i, s in enumerate(sizes)))
EOF
