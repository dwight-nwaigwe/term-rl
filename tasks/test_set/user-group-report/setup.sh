mkdir etc
cat > etc/passwd <<'EOF'
root:x:0:0:root:/root:/bin/bash
daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin
www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
nobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin
alice:x:1000:1000:Alice,,,:/home/alice:/bin/bash
bob:x:1001:1001::/home/bob:/bin/bash
carol:x:1002:100::/home/carol:/bin/zsh
deploy:x:999:999::/srv/deploy:/bin/sh
erin:x:1500:1500::/home/erin:/bin/bash
EOF
cat > etc/group <<'EOF'
root:x:0:
daemon:x:1:
www-data:x:33:alice,deploy
users:x:100:bob
sudo:x:27:alice,erin
docker:x:998:alice,bob,carol
alice:x:1000:
bob:x:1001:
erin:x:1500:erin
deploy:x:999:
nogroup:x:65534:
devs:x:2000:bob,carol,erin,frank
EOF
