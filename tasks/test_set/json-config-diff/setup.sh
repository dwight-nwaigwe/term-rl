python3 - <<'EOF'
import json
json.dump({'server': {'host': '0.0.0.0', 'port': 8080, 'tls': {'enabled': False}}, 'db': {'url': 'pg://a', 'pool': 5}, 'features': ['a', 'b'], 'log': {'level': 'info', 'file': '/var/log/app.log'}}, open("old.json", "w"), indent=2)
json.dump({'server': {'host': '0.0.0.0', 'port': 9090, 'tls': {'enabled': True, 'cert': '/etc/c.pem'}}, 'db': {'url': 'pg://a'}, 'features': ['a', 'b', 'c'], 'log': {'level': 'info', 'file': '/var/log/app.log'}, 'cache': {'ttl': 60}}, open("new.json", "w"), indent=2)
EOF
