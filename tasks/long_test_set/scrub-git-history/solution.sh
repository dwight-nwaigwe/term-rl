cd payments-sdk
git log --all --oneline -- config/prod.env assets/demo.mp4 >/dev/null
FILTER_BRANCH_SQUELCH_WARNING=1 git filter-branch --index-filter 'git rm -q --cached --ignore-unmatch config/prod.env assets/demo.mp4' --prune-empty --tag-name-filter cat -- --all >/dev/null 2>&1
git for-each-ref --format='%(refname)' refs/original | xargs -r -n1 git update-ref -d
git reflog expire --expire=now --all && git gc -q --prune=now
printf 'config/prod.env\n*.mp4\n' > .gitignore && git add .gitignore && git commit -qm "Ignore secrets and media"
