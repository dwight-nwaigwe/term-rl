cat > nginx.conf <<'EOF'
http {
    upstream web_backend {
        server 10.0.0.1:8080;
        server 10.0.0.2:8080;
    }

    upstream api_backend {
        least_conn;
        server 10.0.1.10:9000 weight=3;
        server 10.0.1.11:9000 max_fails=2 fail_timeout=10s;
        # server 10.0.1.12:9000;
        server 10.0.1.13:9000 down;
        server api-spare.internal:9001 backup;
        server   10.0.1.14:9000;   # added in March
    }

    upstream api_backend_v2 {
        server 10.0.2.10:9000;
    }

    server {
        listen 80;
        location /api/ { proxy_pass http://api_backend; }
    }
}
EOF
