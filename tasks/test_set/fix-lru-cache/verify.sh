[ "$(sha256sum < 'cache/test_lru.py' 2>/dev/null | cut -d" " -f1)" = "f3a84915233d34a35ed551b5ac814e03b70d3c384069f8ee3f3449f2f202933e" ] || { echo "cache/test_lru.py was modified or removed"; exit 1; }
(cd cache 2>/dev/null && python3 -m unittest -q >/dev/null 2>&1) || { echo "unit tests fail"; exit 1; }
python3 -I - <<'EOF'
import random, sys
from collections import OrderedDict
sys.path.insert(0, "cache")
from lru import LRUCache
rng = random.Random(9)
for cap in (1, 2, 3, 5):
    c, ref = LRUCache(cap), OrderedDict()
    for step in range(2000):
        k = rng.randint(0, 8)
        if rng.random() < 0.5:
            v = rng.randint(0, 99)
            c.put(k, v); ref[k] = v; ref.move_to_end(k)
            while len(ref) > cap:
                ref.popitem(last=False)
        else:
            want = ref.get(k)
            if k in ref:
                ref.move_to_end(k)
            got = c.get(k)
            if got != want:
                sys.exit(f"capacity {cap}, step {step}: get({k}) = {got}, expected {want}")
        if len(c) != len(ref):
            sys.exit(f"capacity {cap}, step {step}: len = {len(c)}, expected {len(ref)}")
EOF
