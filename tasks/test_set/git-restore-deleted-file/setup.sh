mkdir app && cd app
git init -q -b main
git config user.name "Dev" && git config user.email "dev@example.com"
mkdir config
printf '[app]\nname = demo\nport = 8000\n' > config/app.example.ini
echo 'print("app")' > main.py
git add . && git commit -qm "Initial commit"
printf '[app]\nname = demo\nport = 8080\ndebug = false\n' > config/app.example.ini
git commit -qam "Use port 8080"
echo 'print("app v2")' > main.py
git commit -qam "v2"
git rm -q config/app.example.ini && git commit -qm "Clean up config dir"
echo 'print("app v3")' > main.py
git commit -qam "v3"
