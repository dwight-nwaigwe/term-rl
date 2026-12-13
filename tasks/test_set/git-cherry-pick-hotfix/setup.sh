mkdir svc && cd svc
git init -q -b release
git config user.name "Dev" && git config user.email "dev@example.com"
cat > server.py <<'EOF'
def parse_port(s):
    return int(s.split(":")[1])


def banner():
    return "svc 1.0"
EOF
git add . && git commit -qm "Release 1.0"
git checkout -q -b dev
sed -i 's/svc 1.0/svc 2.0-dev/' server.py && git commit -qam "Bump dev version"
echo "FEATURE_X = True" > flags.py && git add flags.py && git commit -qm "Add feature flags"
python3 - <<'EOF'
s = open("server.py").read()
s = s.replace('    return int(s.split(":")[1])', '    if ":" not in s:\n        return 80\n    return int(s.split(":")[1])')
open("server.py", "w").write(s)
EOF
git commit -qam "Handle missing port in parse_port"
echo "FEATURE_Y = False" >> flags.py && git commit -qam "Add another flag"
git checkout -q release
