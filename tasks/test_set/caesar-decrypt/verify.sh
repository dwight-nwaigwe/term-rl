[ "$(sha256sum < 'message.txt' 2>/dev/null | cut -d" " -f1)" = "fcb74724cbf4e45d2940d3c9f4c46ad6fc47008142dc60177153d5adb88050aa" ] || { echo "message.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = 'Meet me at the old harbour at dawn. Bring the map, the lantern and the second key.\nIf the guards change shifts early, wait by the fish market until the bell rings twice.\nOur rendezvous point is final: do not tell Marco, and burn this note after reading!\n'
try:
    got = open("plain.txt").read()
except OSError:
    sys.exit("plain.txt missing")
if got.rstrip() != want.rstrip():
    sys.exit("plain.txt does not contain the decrypted message")
EOF
