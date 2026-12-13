cd site && git checkout -q feature/footer
git rebase main >/dev/null 2>&1 || true
cat > index.html <<'EOF'
<html>
<head><title>Example Home</title></head>
<body>
<p>Welcome to Example</p>
<footer>(c) 2024 Example Ltd</footer>
</body>
</html>
EOF
git add index.html && GIT_EDITOR=true git rebase --continue >/dev/null
