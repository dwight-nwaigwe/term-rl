jq -r '.[] | select(.geo != null) | "\(.geo.country) \(.user)"' events.json | sort -u | awk '{print $1}' | uniq -c | sort -k1,1nr -k2,2 | awk '{print $2, $1}' > country_users.txt
