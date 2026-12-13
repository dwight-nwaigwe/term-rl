cat > records.jsonl <<'EOF'
{"id": 1, "email": "a@x.org", "age": 30, "tags": ["admin"]}
{"id": 2, "email": "b@x.org", "age": 151, "tags": []}
{"id": 3, "email": "c.x.org", "age": 22, "tags": ["x"]}
{"id": "4", "email": "d@x.org", "age": 40, "tags": []}
{"id": 5, "email": "e@x.org", "age": 18.5, "tags": []}
{"id": 6, "email": "f@x.org", "age": 0, "tags": ["a", "b"]}
{"id": 7, "email": "g@x.org", "age": 70, "tags": ["a", 2]}
{"id": 8, "email": "h@@x.org", "age": 20, "tags": []}
not json at all
{"id": true, "email": "i@x.org", "age": 33, "tags": []}
{"id": 10, "email": "@x.org", "age": 33, "tags": []}
{"id": 11, "email": "k@x.org", "age": 150, "tags": []}
{"id": 12, "email": "l@x.org", "tags": []}
[1, 2, 3]
{"id": 14, "email": "n@x.org", "age": false, "tags": []}
{"id": 15, "email": "o@x.org", "age": 45, "tags": "a,b"}
EOF
