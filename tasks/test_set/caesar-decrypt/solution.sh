python3 - <<'EOF'
enc = open("message.txt").read()
for k in range(26):
    dec = "".join(chr((ord(c) - b - k) % 26 + b) if c.isalpha() else c for c in enc for b in [65 if c.isupper() else 97])
    if "rendezvous" in dec:
        open("plain.txt", "w").write(dec)
        break
EOF
