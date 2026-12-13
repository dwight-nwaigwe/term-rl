awk '$9 == 404 {print $1}' logs/access.log | sort -u | wc -l > unique_404_ips.txt
