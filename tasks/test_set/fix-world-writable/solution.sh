find site -perm -o=w | LC_ALL=C sort > fixed.txt && find site -perm -o=w -exec chmod o-w {} +
