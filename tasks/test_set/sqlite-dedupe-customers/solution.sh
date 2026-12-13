python3 - <<'EOF'
import sqlite3
c = sqlite3.connect("app.db")
c.execute("DELETE FROM customers WHERE id NOT IN (SELECT MIN(id) FROM customers GROUP BY lower(trim(email)))")
c.execute("UPDATE customers SET email = lower(trim(email))")
c.commit()
EOF
