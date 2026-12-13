python3 -I -c "
import sys, zipfile
want = {'data/random1.bin': 60000, 'data/random2.bin': 45000, 'logs/zeros.log': 250000, 'logs/app.log': 100000, 'README.txt': 6}
try:
    got = {i.filename: i.file_size for i in zipfile.ZipFile('archive.zip').infolist()}
except Exception:
    got = None
sys.exit(0 if got == want else 'archive.zip was modified')
" || exit 1
got=$(tr -d '[:space:]' < largest.txt 2>/dev/null)
[ "$got" = "logs/zeros.log" ] || { echo "wrong answer: '$got'"; exit 1; }
