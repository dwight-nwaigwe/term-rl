cd webapp 2>/dev/null || { echo "webapp/ missing"; exit 1; }
want="$(git log --format=%H --grep='^Local settings$' main) config/settings_local.py"
[ "$(git rev-list --count main)" = 10 ] || { echo "history was changed"; exit 1; }
got=$(cat ../leak.txt 2>/dev/null | tr -s ' \t\n' ' ' | sed 's/ $//')
[ "$got" = "$want" ] || { echo "expected '$want', got '$got'"; exit 1; }
