cat > deps.txt <<'EOF'
web: api auth ui
api: db cache logging
auth: db crypto logging
ui: assets i18n
db: logging
cache: logging
crypto:
logging:
assets:
i18n: logging
cli: api logging
EOF
