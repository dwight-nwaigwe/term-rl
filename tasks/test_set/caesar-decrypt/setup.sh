python3 - <<'EOF'
plain = 'Meet me at the old harbour at dawn. Bring the map, the lantern and the second key.\nIf the guards change shifts early, wait by the fish market until the bell rings twice.\nOur rendezvous point is final: do not tell Marco, and burn this note after reading!\n'
k = 11
enc = "".join(chr((ord(c) - b + k) % 26 + b) if c.isalpha() and c.isascii() else c
              for c in plain for b in [65 if c.isupper() else 97])
open("message.txt", "w").write(enc)
EOF
