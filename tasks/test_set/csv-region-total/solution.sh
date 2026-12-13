python3 -c "
import csv
from decimal import Decimal
t = sum(Decimal(r['amount']) for r in csv.DictReader(open('sales.csv')) if r['region'] == 'West')
print(f'{t:.2f}')
" > west_total.txt
