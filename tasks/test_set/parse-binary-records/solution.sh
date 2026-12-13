python3 - <<'EOF'
import struct
b = open("readings.bin", "rb").read()
ver, n = struct.unpack_from("<HH", b, 4)
with open("readings.csv", "w") as f:
    f.write("id,name,value\n")
    for i in range(n):
        sid, val, name = struct.unpack_from("<Id8s", b, 8 + 20 * i)
        name = name.split(b"\0")[0].decode()
        f.write(f"{sid},{name},{val:.3f}\n")
EOF
