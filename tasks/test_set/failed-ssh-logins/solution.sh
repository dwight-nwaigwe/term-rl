grep 'Failed password for' logs/auth.log | sed -E 's/.*Failed password for (invalid user )?([^ ]+) from.*/\2/' | sort | uniq -c | awk '$1 >= 3 {print $2, $1}' | sort -k2,2nr -k1,1 > failed_users.txt
