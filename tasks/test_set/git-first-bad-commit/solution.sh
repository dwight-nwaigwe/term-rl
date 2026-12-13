cd calc
for c in $(git rev-list --reverse main); do
  git checkout -q "$c"
  ./check.sh || { echo "$c" > ../bad_commit.txt; break; }
done
git checkout -q main
