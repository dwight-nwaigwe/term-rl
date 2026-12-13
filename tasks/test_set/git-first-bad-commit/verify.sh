cd calc 2>/dev/null || { echo "calc/ missing"; exit 1; }
want=$(git log --format=%H --grep='^Tweak rounding in addition$' main)
got=$(tr -d '[:space:]' < ../bad_commit.txt 2>/dev/null)
[ -n "$want" ] || { echo "history was modified"; exit 1; }
[ "$got" = "$want" ] || { echo "wrong commit: got '$got'"; exit 1; }
[ "$(git symbolic-ref -q --short HEAD)" = main ] || { echo "not on main"; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "working tree not clean"; exit 1; }
