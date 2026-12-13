ALL="build_runs post_dates index_order links_ok sitemap"
failed=0
ms() { echo "MILESTONE $1 $2"; [ "$2" = PASS ] || failed=1; }
cd site 2>/dev/null || { echo "site/ missing"; for m in $ALL; do ms $m FAIL; done; exit 1; }
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp -a . "$W/s" && rm -rf "$W/s/public"
python3 -I - "$W/s" <<'EOF'
import os, re, subprocess, sys
posts = {'2024-01-15-hello-world.md': ('Hello World', '2024-01-15', 'Welcome to the blog. Next up: [our roadmap](/posts/roadmap.html).'), '2024-02-02-roadmap-2024.md': ('Roadmap 2024', '2024-02-02', 'Here is what we plan. See also [the hello post](/posts/hello-world.html).'), '2024-03-05-spring-update.md': ('Spring Update', '05/03/2024', 'Spring is here. Read the [roadmap](/posts/roadmap-2024.html) and the [archive](/archive.html).'), '2023-12-24-a-holiday-note.md': ('A Holiday Note', '2023-12-24', 'Happy holidays!'), '2024-04-20-zero-downtime-deploys.md': ('Zero Downtime Deploys', '2024-04-20', 'How we deploy. Background in [spring update](/posts/spring-update.html).')}
def fixed_date(fname):
    return fname[:10]
order = sorted(posts, key=lambda f: f[:10], reverse=True)
w = sys.argv[1]
res = {}
def ms(name, ok, why=""):
    print(f"MILESTONE {name} {'PASS' if ok else 'FAIL'}")
    if not ok and why:
        print("  ", why)
    res[name] = ok
def read(p):
    try:
        return open(os.path.join(w, p)).read()
    except OSError:
        return ""
r = subprocess.run(["make", "build"], cwd=w, capture_output=True, text=True, timeout=120)
titles_ok = all(re.search(rf"(?m)^title: {re.escape(t)}$", read("content/" + f)) for f, (t, d, b) in posts.items())
names_ok = sorted(f for f in os.listdir(os.path.join(w, "content")) if f.endswith(".md")) == sorted(posts)
ms("build_runs", r.returncode == 0 and titles_ok and names_ok, f"make build failed or posts renamed/retitled: {r.stderr[-300:]}")
slug = lambda f: f[11:-3]
ok = True
for f, (t, d, b) in posts.items():
    page = read(f"public/posts/{slug(f)}.html")
    if f"<h1>{t}</h1>" not in page or fixed_date(f) not in page:
        ok = False
ms("post_dates", ok, "post pages missing or showing wrong dates")
idx = read("public/index.html")
pos = [idx.find(f'/posts/{slug(f)}.html') for f in order]
ms("index_order", all(p >= 0 for p in pos) and pos == sorted(pos), "index.html does not list all posts newest first")
r = subprocess.run(["make", "check"], cwd=w, capture_output=True, text=True, timeout=120)
want_links = {"2024-01-15-hello-world.md": "/posts/roadmap-2024.html", "2024-02-02-roadmap-2024.md": "/posts/hello-world.html",
              "2024-04-20-zero-downtime-deploys.md": "/posts/spring-update.html"}
links_ok = r.returncode == 0 and all(f'href="{h}"' in read(f"public/posts/{slug(f)}.html") for f, h in want_links.items())
sp = read("public/posts/spring-update.html")
links_ok = links_ok and 'href="/posts/roadmap-2024.html"' in sp and sp.count('href="/index.html"') >= 2
ms("links_ok", links_ok, f"make check failed or links point elsewhere: {r.stdout[-300:]}")
sm = read("public/sitemap.xml")
locs = sorted(re.findall(r"<loc>([^<]+)</loc>", sm))
want = sorted(["https://blog.example.com/index.html"] + [f"https://blog.example.com/posts/{slug(f)}.html" for f in posts])
ms("sitemap", locs == want, f"sitemap locs {locs}")
sys.exit(0 if all(res.values()) else 1)
EOF
