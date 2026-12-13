cd shop 2>/dev/null || { echo "shop/ missing"; exit 1; }
fail() { echo "$1"; exit 1; }
[ "$(git log -1 --format=%s main)" = "Add README" ] && [ "$(git rev-list --count main)" = 2 ] || fail "main changed"
[ "$(git rev-list --count main..feature/search)" = 1 ] || fail "feature/search should have exactly one commit on top of main"
[ "$(git rev-parse feature/search~1)" = "$(git rev-parse main)" ] || fail "the commit's parent is not main"
[ "$(git log -1 --format=%s feature/search)" = "Add search feature" ] || fail "wrong commit message"
[ "$(git show feature/search:search.py)" = "$(printf 'def search(q):\n    return [i for i in [] if q in i]')" ] || fail "search.py content changed"
[ "$(git show feature/search:README.md)" = "$(printf '# Shop\n\nSearch with search(q).')" ] || fail "README.md content changed"
[ "$(git ls-tree -r --name-only feature/search | tr '\n' ' ')" = "README.md search.py shop.py " ] || fail "unexpected files on feature/search"
