[ "$(sha256sum < 'services/billing/requirements.txt' 2>/dev/null | cut -d" " -f1)" = "913334825358de63531d46e428a58eba63a50396d1563681f3b62151bfa1be07" ] || { echo "services/billing/requirements.txt was modified or removed"; exit 1; }
[ "$(sha256sum < 'services/auth/requirements.txt' 2>/dev/null | cut -d" " -f1)" = "4c04df35a5c28f30fcfe9adb1b0dd82c8a051442ab13896db1fd7c427d8d69ec" ] || { echo "services/auth/requirements.txt was modified or removed"; exit 1; }
python3 -I - <<'EOF'
import sys
want = ["pydantic: 1.10.13=auth 2.5.3=billing,search 2.10.0=web", "requests: 2.9.1=search 2.31.0=auth,billing,web",
        "sqlalchemy: 1.4.51=auth 2.0.25=billing"]
try:
    got = [" ".join(l.split()) for l in open("conflicts.txt").read().splitlines() if l.strip()]
except OSError:
    sys.exit("conflicts.txt missing")
if got != want:
    sys.exit(f"expected {want}, got {got}")
EOF
