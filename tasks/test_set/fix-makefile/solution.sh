cd build && cat > Makefile <<'EOF'
all: out/report.txt

out/report.txt: out/unique.txt
	printf 'unique items: ' > $@
	./scripts/count.sh out/unique.txt >> $@

out/unique.txt: src/items.txt
	mkdir -p out
	./scripts/uniq.sh $< > $@

clean:
	rm -rf out
EOF
