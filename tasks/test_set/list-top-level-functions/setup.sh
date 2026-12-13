mkdir -p lib/sub
python3 - <<'EOF'
files = {
    "lib/geometry.py": "import math\n\n\ndef area(r):\n    def sq(x):\n        return x * x\n    return math.pi * sq(r)\n\n\nclass Shape:\n    def perimeter(self):\n        return 0\n\n\nasync def fetch_shape(id):\n    return Shape()\n\n\n# def commented_out():\n#     pass\n",
    "lib/text.py": "def slugify(s):\n    return s.lower().replace(' ', '-')\n\nTEMPLATE = '''\ndef not_a_function():\n    pass\n'''\n\n\ndef _private_helper():\n    pass\n\n\n@staticmethod\ndef decorated(x):\n    return x\n",
    "lib/sub/io.py": "if True:\n    def conditional():\n        pass\n\n\ndef read_all(p):\n    return open(p).read()\n",
}
for p, s in files.items():
    open(p, "w").write(s)
EOF
