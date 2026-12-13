cd webapp && c=$(git log --reverse --format=%H -G 'AKIA[0-9A-Z]{16}' | head -1) && f=$(git show --format= --name-only "$c" | head -1) && echo "$c $f" > ../leak.txt
