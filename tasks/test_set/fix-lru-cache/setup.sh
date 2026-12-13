mkdir cache
cat > cache/lru.py <<'EOF'
class LRUCache:
    def __init__(self, capacity):
        self.capacity = capacity
        self.data = {}
        self.order = []

    def get(self, key):
        return self.data.get(key)

    def put(self, key, value):
        if key not in self.data:
            self.order.append(key)
        self.data[key] = value
        if len(self.data) >= self.capacity:
            old = self.order.pop(0)
            del self.data[old]

    def __len__(self):
        return len(self.data)
EOF
cat > cache/test_lru.py <<'EOF'
import unittest
from lru import LRUCache


class T(unittest.TestCase):
    def test_capacity(self):
        c = LRUCache(2)
        c.put("a", 1); c.put("b", 2)
        self.assertEqual(len(c), 2)
        self.assertEqual(c.get("a"), 1)

    def test_eviction_respects_get(self):
        c = LRUCache(2)
        c.put("a", 1); c.put("b", 2); c.get("a"); c.put("c", 3)
        self.assertIsNone(c.get("b"))
        self.assertEqual(c.get("a"), 1)


if __name__ == "__main__":
    unittest.main()
EOF
