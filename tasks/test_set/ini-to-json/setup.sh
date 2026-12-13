cat > settings.ini <<'EOF'
; service configuration
[server]
Host = 0.0.0.0
Port = 8443
MaxConnections = 512
tlsCert = /etc/ssl/server.pem

[database]
# primary only
URL = postgres://db:5432/main
PoolSize = 20
timeout_ms = 1500

[Logging]
Level = INFO
Format = %%(asctime)s %%(message)s
EOF
