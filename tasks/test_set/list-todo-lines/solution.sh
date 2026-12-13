grep -rn --include='*.py' 'TODO' src | cut -d: -f1,2 | sort -t: -k1,1 -k2,2n > todo.txt
