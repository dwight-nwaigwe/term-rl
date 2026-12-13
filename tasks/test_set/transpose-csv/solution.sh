python3 -c "
import csv
rows = list(csv.reader(open('grid.csv', newline='')))
csv.writer(open('transposed.csv', 'w', newline='')).writerows(zip(*rows))
"
