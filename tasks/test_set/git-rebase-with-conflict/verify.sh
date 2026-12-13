cd site 2>/dev/null || { echo "site/ missing"; exit 1; }
fail() { echo "$1"; exit 1; }
[ -d .git/rebase-merge ] || [ -d .git/rebase-apply ] && fail "rebase still in progress"
[ "$(git log -1 --format=%s main)" = "New title" ] && [ "$(git rev-list --count main)" = 2 ] || fail "main changed"
git merge-base --is-ancestor main feature/footer || fail "feature/footer is not based on main"
[ -z "$(git rev-list --merges main..feature/footer)" ] || fail "feature/footer contains merge commits"
[ "$(git rev-list --count main..feature/footer)" -ge 1 ] || fail "feature/footer has no commits on top of main"
page=$(git show feature/footer:index.html)
echo "$page" | grep -q '<title>Example Home</title>' || fail "main's title is missing"
echo "$page" | grep -q '<footer>(c) 2024 Example Ltd</footer>' || fail "the feature's footer is missing"
echo "$page" | grep -qE '<<<<<<<|>>>>>>>|=======' && fail "conflict markers left in index.html"
git cat-file -e feature/footer:style.css 2>/dev/null || fail "style.css commit lost"
[ -z "$(git status --porcelain)" ] || fail "working tree not clean"
