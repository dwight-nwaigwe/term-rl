cat > defaults.env <<'EOF'
# Application defaults
APP_NAME=inventory
APP_PORT=8080
DB_HOST=localhost
DB_PORT=5432
DB_URL=postgres://app@localhost:5432/app?sslmode=disable
LOG_LEVEL=info

CACHE_TTL=300
FEATURE_FLAGS=a=1,b=0
EOF
cat > override.env <<'EOF'
# Production overrides
APP_PORT=80
# DB_HOST=db.internal
LOG_LEVEL=warning
FEATURE_FLAGS=a=1,b=1,c=1

SENTRY_DSN=https://key@sentry.example.com/12
DB_URL=postgres://app@db.prod:5432/app?sslmode=require
EOF
