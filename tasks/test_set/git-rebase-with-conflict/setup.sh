mkdir site && cd site
git init -q -b main
git config user.name "Dev" && git config user.email "dev@example.com"
cat > index.html <<'EOF'
<html>
<head><title>Old Title</title></head>
<body>
<p>Welcome</p>
<footer>old footer</footer>
</body>
</html>
EOF
git add . && git commit -qm "Initial page"
git checkout -q -b feature/footer
sed -i 's#<footer>old footer</footer>#<footer>(c) 2024 Example Ltd</footer>#; s#<p>Welcome</p>#<p>Welcome!</p>#' index.html
git commit -qam "New footer"
echo "body { margin: 0 }" > style.css && git add style.css && git commit -qm "Add stylesheet"
git checkout -q main
sed -i 's#<title>Old Title</title>#<title>Example Home</title>#; s#<p>Welcome</p>#<p>Welcome to Example</p>#' index.html
git commit -qam "New title"
