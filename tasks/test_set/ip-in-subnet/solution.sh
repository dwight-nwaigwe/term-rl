python3 -c "
import ipaddress
n = ipaddress.ip_network('10.20.0.0/14')
print(''.join(l for l in open('ips.txt') if ipaddress.ip_address(l.strip()) in n), end='')
" > inside.txt
