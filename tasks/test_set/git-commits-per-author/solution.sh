cd repo && git log --no-merges --format=%ae main | sort | uniq -c | sort -k1,1nr -k2,2 | awk '{print $1, $2}' > ../authors.txt
