mkdir -p build/src build/scripts && cd build
printf 'b\na\nc\na\n' > src/items.txt
printf '#!/bin/sh\nsort -u "$1"\n' > scripts/uniq.sh
printf '#!/bin/sh\nwc -l < "$1" | tr -d " "\n' > scripts/count.sh
chmod +x scripts/*.sh
cat > Makefile <<'EOF'
all: out/report.txt

out/report.txt: out/unique.txt
    printf 'unique items: ' > $@
    ./scripts/count.sh out/unique.txt >> $@

out/unique.txt: src/item.txt
	./scripts/uniq.sh $< > $@

clean:
	rm -rf out
EOF
