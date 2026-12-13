cd site
sed -i 's/"article.html"/"post.html"/' config.json
sed -i 's#^date: 05/03/2024#date: 2024-03-05#' content/2024-03-05-spring-update.md
sed -i 's#(/posts/roadmap.html)#(/posts/roadmap-2024.html)#' content/2024-01-15-hello-world.md
sed -i 's#(/archive.html)#(/index.html)#' content/2024-03-05-spring-update.md
python3 - <<'EOF'
s = open("build.py").read()
s = s.replace('sorted(posts, key=lambda p: p["title"])', 'sorted(posts, key=lambda p: p["date"], reverse=True)')
s = s.replace('urls = [cfg["base_url"] + "/index.html"]', 'urls = [cfg["base_url"] + "/index.html"] + [cfg["base_url"] + f"/posts/{p[\'slug\']}.html" for p in posts]')
open("build.py", "w").write(s)
EOF
make check
