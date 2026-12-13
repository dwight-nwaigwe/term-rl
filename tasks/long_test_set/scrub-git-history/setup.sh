mkdir payments-sdk && cd payments-sdk
git init -q -b main
git config user.name "Dev" && git config user.email "dev@example.com"
c() { git add -A && git commit -qm "$1"; }
mkdir -p src config docs assets
printf '__version__ = "1.0.0"\n' > src/__init__.py; printf '# Payments SDK\n' > README.md; c "Initial SDK skeleton"
printf 'class Client:\n    def __init__(self, key):\n        self.key = key\n' > src/client.py; c "Add HTTP client"
printf 'def retry(fn, n=3):\n    for _ in range(n - 1):\n        try:\n            return fn()\n        except IOError:\n            pass\n    return fn()\n' > src/retry.py; c "Add retry logic"
printf 'STRIPE_KEY=sk_live_51Hx8sQk2eZvKYlo2C0abcdef\nDB_PASSWORD=hunter2\n' > config/prod.env
printf 'import os\n\ndef load(path="config/prod.env"):\n    return dict(l.strip().split("=", 1) for l in open(path) if "=" in l)\n' > src/config.py; c "Add local config loading"
python3 -c "import random; r = random.Random(7); open('assets/demo.mp4', 'wb').write(bytes(r.getrandbits(8) for _ in range(1500000)))"; c "Add demo video"
printf 'def charge(client, cents):\n    return {"ok": True, "cents": cents}\n' > src/charge.py; c "Add charge API"
printf 'STRIPE_KEY=sk_live_51Hx8sQk2eZvKYlo2C9zyxwvu\nDB_PASSWORD=correct-horse\n' > config/prod.env; c "Rotate keys"
git tag v1.0
printf 'def refund(client, charge_id):\n    return {"ok": True, "id": charge_id}\n' > src/refund.py; c "Add refunds"
git branch release/1.x
git rm -q config/prod.env && mkdir -p config && printf 'config/prod.env.example: STRIPE_KEY=sk_test_xxx\n' > config/README; c "Stop tracking env file"
printf '# Payments SDK\n\nUsage: Client(key).charge(100)\n' > README.md; c "Docs: usage"
git checkout -q release/1.x
printf 'def refund(client, charge_id, reason=None):\n    return {"ok": True, "id": charge_id, "reason": reason}\n' > src/refund.py; c "Backport refund reasons"
git checkout -q main
printf 'def verify(sig, body):\n    return bool(sig)\n' > src/webhooks.py; c "Add webhooks"
printf '__version__ = "1.1.0"\n' > src/__init__.py; c "Bump version to 1.1.0"
git tag -a v1.1 -m "Release 1.1"
