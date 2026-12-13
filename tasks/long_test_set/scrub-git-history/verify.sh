ALL="secrets_removed video_removed history_preserved refs_rewritten gitignore_added"
failed=0
ms() { echo "MILESTONE $1 $2"; [ "$2" = PASS ] || failed=1; }
cd payments-sdk 2>/dev/null || { echo "payments-sdk/ missing"; for m in $ALL; do ms $m FAIL; done; exit 1; }
revs=$(git rev-list --all 2>/dev/null)
ok=PASS
[ -n "$revs" ] || ok=FAIL
for r in $revs; do
  git ls-tree -r --name-only "$r" | grep -qx 'config/prod.env' && { ok=FAIL; break; }
done
git rev-list --all --objects | cut -d' ' -f1 | git cat-file --batch-check='%(objectname) %(objecttype)' | awk '$2 == "blob" {print $1}' \
  | while read -r b; do git cat-file -p "$b" | grep -q 'sk_live_' && { echo leak; break; }; done | grep -q leak && ok=FAIL
ms secrets_removed $ok
ok=PASS
[ -n "$revs" ] || ok=FAIL
for r in $revs; do git ls-tree -r --name-only "$r" | grep -q '\.mp4$' && { ok=FAIL; break; }; done
ms video_removed $ok

ok=PASS
python3 -I - "$(git log --reverse --format=%s main 2>/dev/null)" "$(git log --reverse --format=%s release/1.x 2>/dev/null)" <<'EOF' || ok=FAIL
import sys
opt = {"Add demo video", "Rotate keys"}
base = ["Initial SDK skeleton", "Add HTTP client", "Add retry logic", "Add local config loading", "Add demo video", "Add charge API", "Rotate keys", "Add refunds"]
want = {"main": base + ["Stop tracking env file", "Docs: usage", "Add webhooks", "Bump version to 1.1.0", "Ignore secrets and media"],
        "release/1.x": base + ["Backport refund reasons"]}
for name, got in (("main", sys.argv[1].splitlines()), ("release/1.x", sys.argv[2].splitlines())):
    full = want[name]
    if [x for x in got if x not in opt] != [x for x in full if x not in opt] or [x for x in full if x in got] != got:
        sys.exit(f"{name} history: {got}")
EOF
[ "$(git ls-tree -r --name-only main 2>/dev/null | paste -sd' ')" = ".gitignore README.md config/README src/__init__.py src/charge.py src/client.py src/config.py src/refund.py src/retry.py src/webhooks.py" ] || { echo "files on main differ"; ok=FAIL; }
[ "$(git show main:src/__init__.py 2>/dev/null)" = '__version__ = "1.1.0"' ] || ok=FAIL
git show release/1.x:src/refund.py 2>/dev/null | grep -q 'reason=None' || ok=FAIL
git show main:src/config.py 2>/dev/null | grep -q 'config/prod.env' || ok=FAIL
ms history_preserved $ok

ok=PASS
[ "$(git for-each-ref --format='%(refname)' | grep -v '^refs/remotes/' | sort | paste -sd' ')" = "refs/heads/main refs/heads/release/1.x refs/tags/v1.0 refs/tags/v1.1" ] || { echo "refs: $(git for-each-ref --format='%(refname)' | paste -sd' ')"; ok=FAIL; }
case "$(git log -1 --format=%s 'v1.0^{commit}' 2>/dev/null)" in "Add charge API"|"Rotate keys") ;; *) echo "v1.0 does not point at the rewritten release commit"; ok=FAIL ;; esac
git cat-file -e 'v1.0^{commit}:src/charge.py' 2>/dev/null && ! git cat-file -e 'v1.0^{commit}:src/refund.py' 2>/dev/null || ok=FAIL
git merge-base --is-ancestor v1.0 main 2>/dev/null || ok=FAIL
for r in v1.0 v1.1 release/1.x; do git cat-file -e "$r^{commit}:config/prod.env" 2>/dev/null && { echo "$r still has the credentials file"; ok=FAIL; }; done
[ "$(git log -1 --format=%s 'v1.1^{commit}' 2>/dev/null)" = "Bump version to 1.1.0" ] && git merge-base --is-ancestor v1.1 main 2>/dev/null || ok=FAIL
[ "$(git log -1 --format=%s "$(git merge-base main release/1.x 2>/dev/null)" 2>/dev/null)" = "Add refunds" ] || { echo "release/1.x does not branch from the rewritten main"; ok=FAIL; }
ms refs_rewritten $ok

ok=PASS
[ "$(git log -1 --format=%s main 2>/dev/null)" = "Ignore secrets and media" ] || ok=FAIL
[ "$(git diff --name-only main~1 main 2>/dev/null)" = ".gitignore" ] || ok=FAIL
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
git show main:.gitignore > "$W/gi" 2>/dev/null || ok=FAIL
(cd "$W" && git init -q . && cp gi .gitignore && mkdir -p config assets && touch config/prod.env assets/x.mp4 keep.txt && \
  git check-ignore -q config/prod.env && git check-ignore -q assets/x.mp4 && ! git check-ignore -q keep.txt) || ok=FAIL
[ "$(git symbolic-ref -q --short HEAD)" = main ] && [ -z "$(git status --porcelain)" ] || { echo "main not checked out cleanly"; ok=FAIL; }
ms gitignore_added $ok
exit $failed
