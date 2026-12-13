norm() { tr -d '\r' < "$1" | tr 'A-Z' 'a-z' | sed 's/[[:space:]]//g' | grep -v '^$' | LC_ALL=C sort -u; }
norm old_hosts.txt > /tmp/o_$$; norm new_hosts.txt > /tmp/n_$$
LC_ALL=C comm -13 /tmp/o_$$ /tmp/n_$$ > added.txt
LC_ALL=C comm -23 /tmp/o_$$ /tmp/n_$$ > removed.txt
rm -f /tmp/o_$$ /tmp/n_$$
