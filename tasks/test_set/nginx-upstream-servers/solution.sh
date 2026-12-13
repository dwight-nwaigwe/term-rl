awk '/upstream api_backend \{/ {f = 1; next} f && /\}/ {f = 0} f' nginx.conf | sed 's/#.*//' | grep -w server | grep -vw down | awk '{sub(/;/, "", $2); print $2}' > api_servers.txt
