mkdir -p site/templates site/content && cd site
cat > build.py <<'PYEOF'
"""Tiny static site generator: python3 build.py (run from site/)."""
import json, os, re, shutil
from datetime import datetime


def read_post(path):
    text = open(path).read()
    _, front, body = text.split("---\n", 2)
    meta = dict(line.split(": ", 1) for line in front.strip().splitlines())
    meta["date"] = datetime.strptime(meta["date"], "%Y-%m-%d").date()
    meta["slug"] = os.path.basename(path)[11:-3]
    meta["body"] = body
    return meta


def md_to_html(md):
    html = []
    for para in md.strip().split("\n\n"):
        para = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r'<a href="\2">\1</a>', para)
        html.append(f"<p>{para}</p>")
    return "\n".join(html)


def main():
    cfg = json.load(open("config.json"))
    tpl = {k: open(os.path.join("templates", v)).read() for k, v in cfg["templates"].items()}
    shutil.rmtree("public", ignore_errors=True)
    os.makedirs("public/posts")
    posts = [read_post(os.path.join("content", f)) for f in sorted(os.listdir("content")) if f.endswith(".md")]
    for p in posts:
        page = tpl["post"].replace("{{title}}", p["title"]).replace("{{date}}", p["date"].isoformat()).replace("{{body}}", md_to_html(p["body"]))
        open(f"public/posts/{p['slug']}.html", "w").write(page)
    items = "\n".join(f'<li><a href="/posts/{p["slug"]}.html">{p["title"]}</a> {p["date"].isoformat()}</li>'
                      for p in sorted(posts, key=lambda p: p["title"]))
    open("public/index.html", "w").write(tpl["index"].replace("{{posts}}", items))
    urls = [cfg["base_url"] + "/index.html"]
    open("public/sitemap.xml", "w").write('<?xml version="1.0"?>\n<urlset>\n' + "".join(f"  <url><loc>{u}</loc></url>\n" for u in urls) + "</urlset>\n")


if __name__ == "__main__":
    main()
PYEOF
cat > check_links.py <<'PYEOF'
"""Check that every internal link in public/ points to an existing page: python3 check_links.py"""
import os, re, sys

bad = []
for root, _, files in os.walk("public"):
    for f in files:
        if f.endswith(".html"):
            p = os.path.join(root, f)
            for href in re.findall(r'href="(/[^"#]*)', open(p).read()):
                if not os.path.exists("public" + href):
                    bad.append(f"{p}: {href}")
print("\n".join(bad) or "all links ok")
sys.exit(1 if bad else 0)
PYEOF
printf 'build:\n\tpython3 build.py\n\ncheck: build\n\tpython3 check_links.py\n' > Makefile
cat > config.json <<'EOF'
{"base_url": "https://blog.example.com", "templates": {"post": "article.html", "index": "index.html"}}
EOF
printf '<html><body><h1>{{title}}</h1><p class="date">{{date}}</p>\n{{body}}\n<a href="/index.html">Home</a></body></html>\n' > templates/post.html
printf '<html><body><h1>Blog</h1><ul>\n{{posts}}\n</ul></body></html>\n' > templates/index.html
python3 - <<'EOF'
posts = {'2024-01-15-hello-world.md': ('Hello World', '2024-01-15', 'Welcome to the blog. Next up: [our roadmap](/posts/roadmap.html).'), '2024-02-02-roadmap-2024.md': ('Roadmap 2024', '2024-02-02', 'Here is what we plan. See also [the hello post](/posts/hello-world.html).'), '2024-03-05-spring-update.md': ('Spring Update', '05/03/2024', 'Spring is here. Read the [roadmap](/posts/roadmap-2024.html) and the [archive](/archive.html).'), '2023-12-24-a-holiday-note.md': ('A Holiday Note', '2023-12-24', 'Happy holidays!'), '2024-04-20-zero-downtime-deploys.md': ('Zero Downtime Deploys', '2024-04-20', 'How we deploy. Background in [spring update](/posts/spring-update.html).')}
def fixed_date(fname):
    return fname[:10]
order = sorted(posts, key=lambda f: f[:10], reverse=True)
for f, (title, date, body) in posts.items():
    open("content/" + f, "w").write(f"---\ntitle: {title}\ndate: {date}\n---\n{body}\n")
EOF
