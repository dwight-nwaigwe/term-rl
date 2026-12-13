jq -r '.[] | select(.active == true and .age >= 30) | .name' users.json | sort > active_30plus.txt
