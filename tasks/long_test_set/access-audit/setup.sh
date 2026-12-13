mkdir -p server/etc/sudoers.d hr
cd server
cat > etc/passwd <<'EOF'
root:x:0:0:root:/root:/bin/bash
daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin
toor:x:0:0::/root:/bin/sh
alice:x:1000:1000:Alice Moreau:/home/alice:/bin/bash
bob:x:1001:1001:Bob Iyer:/home/bob:/bin/bash
cdiaz:x:1002:1002:Carmen Diaz:/home/cdiaz:/bin/bash
dkim:x:1003:1003:Dae Kim:/home/dkim:/bin/bash
eve:x:1004:1004:Eve Novak:/home/eve:/bin/bash
frank:x:1005:1005:Frank Osei:/home/frank:/bin/bash
svc_backup:x:0:1006:backup service:/var/backups:/bin/sh
grace:x:1007:1007:Grace Ho:/home/grace:/bin/bash
EOF
cat > etc/shadow <<'EOF'
root:$6$r00t$hashroot:19800:0:99999:7:::
daemon:*:19800:0:99999:7:::
toor:$6$t00r$hashtoor:19800:0:99999:7:::
alice:$6$al$hashalice:19800:0:99999:7:::
bob:$6$bo$hashbob:19800:0:99999:7:::
cdiaz:$6$cd$hashcdiaz:19800:0:99999:7:::
dkim:!$6$dk$hashdkim:19800:0:99999:7:::
eve:$6$ev$hasheve:19800:0:99999:7:::
frank:$6$fr$hashfrank:19800:0:99999:7:::
svc_backup:*:19800:0:99999:7:::
grace:$6$gr$hashgrace:19800:0:99999:7:::
EOF
cat > etc/group <<'EOF'
root:x:0:
sudo:x:27:alice,cdiaz,frank
docker:x:998:bob,eve,cdiaz,grace
adm:x:4:eve
alice:x:1000:
bob:x:1001:
cdiaz:x:1002:
dkim:x:1003:
eve:x:1004:
frank:x:1005:
grace:x:1007:
devs:x:2000:alice,bob,cdiaz,dkim,eve,frank,grace
EOF
printf '# ops team\n%%sudo ALL=(ALL:ALL) ALL\nbob ALL=(root) NOPASSWD: /usr/bin/systemctl restart app\n' > etc/sudoers.d/10-ops
cat > etc/sudoers.d/90-contractors <<'EOF'
# contractors (temporary)
cdiaz ALL=(ALL) NOPASSWD:ALL
eve   ALL=(ALL) ALL
frank ALL=(root) /usr/bin/journalctl
Defaults:eve !requiretty
EOF
chmod 440 etc/sudoers.d/10-ops && chmod 666 etc/sudoers.d/90-contractors
python3 - <<'EOF'
import os
keys = {'cdiaz': ['ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIcd1 cdiaz@ws-12', 'ssh-rsa AAAAB3NzaC1yc2EAAAADAQABcd2 cdiaz@laptop'], 'eve': ['ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIev1 eve@laptop'], 'alice': ['ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIal1 alice@mac', 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIev1 eve@laptop', 'ssh-rsa AAAAB3NzaC1yc2EAAAADAQABal2 alice@desktop'], 'bob': ['# deploy key', 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIbo1 bob@ci', 'ssh-rsa AAAAB3NzaC1yc2EAAAADAQABcd2 cdiaz@laptop'], 'frank': ['ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIfr1 frank@home'], 'grace': ['ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIgr1 grace@x1']}
for u, ks in keys.items():
    os.makedirs(f"home/{u}/.ssh", exist_ok=True)
    open(f"home/{u}/.ssh/authorized_keys", "w").write("\n".join(ks) + "\n")
EOF
cd ..
cat > hr/departed.csv <<'EOF'
name,left_on,notes
Carmen Diaz,2024-02-10,contract ended
Eve Novak,2024-03-31,
Frank Osei,2024-07-15,"moving to partner team, keep access until then"
Hank Lopez,2024-01-05,never had server access
EOF
