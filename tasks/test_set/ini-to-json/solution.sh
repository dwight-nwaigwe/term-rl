python3 - <<'EOF'
import configparser, json
c = configparser.RawConfigParser()
c.optionxform = str
c.read("settings.ini")
json.dump({s: dict(c[s]) for s in c.sections()}, open("settings.json", "w"), indent=2)
EOF
