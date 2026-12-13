mkdir repo && cd repo
git init -q -b main
commit() { git -c user.name="$1" -c user.email="$2" commit -q --allow-empty -m "$3"; }
commit Ana ana@corp.io "init"
i=0
for who in "Ben ben@corp.io" "Ana ana@corp.io" "Chen chen@corp.io" "Ben ben@corp.io" "Ana ana@corp.io" "Dee dee@corp.io"; do
  set -- $who; i=$((i + 1)); git checkout -q -b "f$i"
  commit "$1" "$2" "work $i a"; commit "$1" "$2" "work $i b"
  [ $((i % 2)) = 0 ] && commit "$1" "$2" "work $i c"
  git checkout -q main
  git -c user.name=Merger -c user.email=merge-bot@corp.io merge -q --no-ff -m "Merge f$i" "f$i"
done
commit Chen chen@corp.io "hotfix"
commit "Ben B" ben@corp.io "docs"
git checkout -q -b scratch && commit Zed zed@corp.io "unmerged work" && git checkout -q main
