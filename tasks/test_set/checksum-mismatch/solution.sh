cd downloads && sha256sum -c SHA256SUMS 2>/dev/null | grep -E ': FAILED' | sed -E 's/: FAILED.*$//' | LC_ALL=C sort > ../bad_files.txt
