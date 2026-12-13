[ "$(sha256sum < 'words.txt' 2>/dev/null | cut -d" " -f1)" = "60955fe2fe61bd3c0a3781e8c91fb9fae5766a97a55bc260d75f161f974e0c02" ] || { echo "words.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["listen Silent enlist inlets", "stone tones notes onset", "apple papel", "rat tar art", "star tars"]
try:
    got = [" ".join(l.split()) for l in open("anagrams.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("anagrams.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
