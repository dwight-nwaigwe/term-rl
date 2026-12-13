cat > values.env <<'EOF'
APP_NAME=orders
PORT=8081
DB_HOST=db.internal
LOG_LEVEL=
GREETING=Hello, world
EOF
cat > template.conf <<'EOF'
name = ${APP_NAME}
listen = 0.0.0.0:${PORT:-80}
db = postgres://${DB_HOST}:${DB_PORT:-5432}/${APP_NAME}
log_level = ${LOG_LEVEL:-info}
workers = ${WORKERS:-4}
banner = "${GREETING}"
missing = [${NOT_SET}]
price = $5 and $PORT stay literal
EOF
