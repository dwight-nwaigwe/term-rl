ALL="accounts_locked groups_cleaned sudo_cleaned keys_cleaned report_correct"
failed=0
ms() { echo "MILESTONE $1 $2"; [ "$2" = PASS ] || failed=1; }
[ "$(sha256sum < 'server/etc/passwd' 2>/dev/null | cut -d" " -f1)" = "870eb5f0cec52ab9a2ad94164bc087951b0341f45f5a71ee8dfdb9176765d8eb" ] || { echo "server/etc/passwd was modified or removed"; exit 1; }
cd server 2>/dev/null || { echo "server/ missing"; for m in $ALL; do ms $m FAIL; done; exit 1; }
python3 -I - <<'EOF'
import json, os, stat, sys
keys = {'cdiaz': ['ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIcd1 cdiaz@ws-12', 'ssh-rsa AAAAB3NzaC1yc2EAAAADAQABcd2 cdiaz@laptop'], 'eve': ['ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIev1 eve@laptop'], 'alice': ['ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIal1 alice@mac', 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIev1 eve@laptop', 'ssh-rsa AAAAB3NzaC1yc2EAAAADAQABal2 alice@desktop'], 'bob': ['# deploy key', 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIbo1 bob@ci', 'ssh-rsa AAAAB3NzaC1yc2EAAAADAQABcd2 cdiaz@laptop'], 'frank': ['ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIfr1 frank@home'], 'grace': ['ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIgr1 grace@x1']}
res = {}
def ms(name, ok, why=""):
    print(f"MILESTONE {name} {'PASS' if ok else 'FAIL'}")
    if not ok and why:
        print("  ", why)
    res[name] = ok
def read(p):
    try:
        return open(p).read()
    except OSError:
        return ""
shadow = [l for l in read("etc/shadow").splitlines() if l.strip()]
want_shadow = ["root:$6$r00t$hashroot:19800:0:99999:7:::", "daemon:*:19800:0:99999:7:::", "toor:$6$t00r$hashtoor:19800:0:99999:7:::",
               "alice:$6$al$hashalice:19800:0:99999:7:::", "bob:$6$bo$hashbob:19800:0:99999:7:::", "cdiaz:!$6$cd$hashcdiaz:19800:0:99999:7:::",
               "dkim:!$6$dk$hashdkim:19800:0:99999:7:::", "eve:!$6$ev$hasheve:19800:0:99999:7:::", "frank:$6$fr$hashfrank:19800:0:99999:7:::",
               "svc_backup:*:19800:0:99999:7:::", "grace:$6$gr$hashgrace:19800:0:99999:7:::"]
ms("accounts_locked", shadow == want_shadow, "etc/shadow is not as expected")
groups = [l for l in read("etc/group").splitlines() if l.strip()]
want_groups = ["root:x:0:", "sudo:x:27:alice,frank", "docker:x:998:bob,grace", "adm:x:4:", "alice:x:1000:", "bob:x:1001:",
               "cdiaz:x:1002:", "dkim:x:1003:", "eve:x:1004:", "frank:x:1005:", "grace:x:1007:", "devs:x:2000:alice,bob,dkim,frank,grace"]
ms("groups_cleaned", groups == want_groups, "etc/group is not as expected")
def rules(p):
    return [" ".join(l.split()) for l in read(p).splitlines() if l.strip() and not l.lstrip().startswith("#")]
ops_ok = rules("etc/sudoers.d/10-ops") == ["%sudo ALL=(ALL:ALL) ALL", "bob ALL=(root) NOPASSWD: /usr/bin/systemctl restart app"]
con_ok = rules("etc/sudoers.d/90-contractors") == ["frank ALL=(root) /usr/bin/journalctl"]
modes = [stat.S_IMODE(os.stat(os.path.join("etc/sudoers.d", f)).st_mode) for f in sorted(os.listdir("etc/sudoers.d"))] if os.path.isdir("etc/sudoers.d") else []
ms("sudo_cleaned", ops_ok and con_ok and modes == [0o440, 0o440], f"sudoers.d rules or modes wrong (modes {[oct(m) for m in modes]})")
gone_keys = {k.split()[1] for u in ("cdiaz", "eve") for k in keys[u]}
ok = True
for u, ks in keys.items():
    p = f"home/{u}/.ssh/authorized_keys"
    got = [l.strip() for l in read(p).splitlines() if l.strip()]
    want = [] if u in ("cdiaz", "eve") else [k for k in ks if k.startswith("#") or k.split()[1] not in gone_keys]
    if not os.path.exists(p) or got != want:
        ok = False
ms("keys_cleaned", ok, "authorized_keys files are not as expected")
try:
    rep = json.load(open("../audit/report.json"))
except (OSError, ValueError):
    rep = None
want = {"uid0_accounts": ["svc_backup", "toor"], "locked_accounts": ["cdiaz", "eve"], "ssh_keys_removed": 5, "sudo_rules_removed": 3}
ms("report_correct", rep == want, f"audit/report.json: got {rep}, expected {want}")
sys.exit(0 if all(res.values()) else 1)
EOF
