cat > page.html <<'EOF'
<html><head><link href="/static/site.css" rel="stylesheet"></head>
<body>
<nav><a href="/">Home</a> | <a href='../api/index.html'>API</a> | <a href="setup.html#install">Setup</a></nav>
<p>See <a class="x" href="setup.html">setup</a>, <a href="./faq.html">FAQ</a> and
<A HREF="https://other.org/page?q=1&amp;r=2">elsewhere</A>.</p>
<a href="mailto:help@example.com">Mail us</a>
<a href="javascript:void(0)">Menu</a>
<a href="#top">Top</a>
<a href="//cdn.example.net/lib.js">CDN</a>
<!-- <a href="/hidden.html">old</a> -->
<a name="anchor-only">no href</a>
<img src="/img/logo.png">
</body></html>
EOF
