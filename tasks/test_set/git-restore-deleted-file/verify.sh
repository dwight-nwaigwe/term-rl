cd app 2>/dev/null || { echo "app/ missing"; exit 1; }
fail() { echo "$1"; exit 1; }
[ "$(git log -1 --format=%s main)" = "Restore config/app.example.ini" ] || fail "last commit on main has the wrong message"
[ "$(git show main:config/app.example.ini 2>/dev/null)" = "$(printf '[app]\nname = demo\nport = 8080\ndebug = false')" ] || fail "restored file has the wrong content"
[ "$(git diff --name-only main~1 main)" = "config/app.example.ini" ] || fail "the commit changes other files"
[ "$(git rev-list --count main)" = "6" ] || fail "history was rewritten"
[ -z "$(git status --porcelain)" ] || fail "working tree not clean"
