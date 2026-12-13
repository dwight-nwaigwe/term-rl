[ "$(sha256sum < 'build/src/items.txt' 2>/dev/null | cut -d" " -f1)" = "64fc772bee34e0ecc69e22e8aa24b1b5ee2f8312f36f01cd15125d74626a2613" ] || { echo "build/src/items.txt was modified or removed"; exit 1; }
[ "$(sha256sum < 'build/scripts/uniq.sh' 2>/dev/null | cut -d" " -f1)" = "b331fe9335e690e4f1e9bcddcecf93e36fbb0d5ab7138e2bca9f8ee0133c9a84" ] || { echo "build/scripts/uniq.sh was modified or removed"; exit 1; }
[ "$(sha256sum < 'build/scripts/count.sh' 2>/dev/null | cut -d" " -f1)" = "8ef0b473113c67f74ee24b3b4f69b90e16251000cac4a8e2240b2bdc2bd22ba5" ] || { echo "build/scripts/count.sh was modified or removed"; exit 1; }
cd build 2>/dev/null || { echo "build/ missing"; exit 1; }
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp -a . "$W/b" && cd "$W/b" && rm -rf out
timeout 60 make >/dev/null 2>&1 || { echo "make fails from a clean state"; exit 1; }
[ "$(cat out/report.txt 2>/dev/null)" = "unique items: 3" ] || { echo "out/report.txt is wrong: $(cat out/report.txt 2>/dev/null)"; exit 1; }
