[ "$(sha256sum < 'schedules.txt' 2>/dev/null | cut -d" " -f1)" = "faeef92e0a372b3072b68eadc4447b5f88836ddd1cb48e8d083334c5f171cb1c" ] || { echo "schedules.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["*/20 * * * * -> 2024-02-27 22:40, 2024-02-27 23:00, 2024-02-27 23:20",
        "0 9 * * 1-5 -> 2024-02-28 09:00, 2024-02-29 09:00, 2024-03-01 09:00",
        "30 2 29 * * -> 2024-02-29 02:30, 2024-03-29 02:30, 2024-04-29 02:30",
        "15 0,12 1 3 * -> 2024-03-01 00:15, 2024-03-01 12:15, 2025-03-01 00:15",
        "0 */6 * * 0 -> 2024-03-03 00:00, 2024-03-03 06:00, 2024-03-03 12:00",
        "5-15/5 23 * * * -> 2024-02-27 23:05, 2024-02-27 23:10, 2024-02-27 23:15"]
try:
    got = [" ".join(l.split()) for l in open("next_runs.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("next_runs.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
