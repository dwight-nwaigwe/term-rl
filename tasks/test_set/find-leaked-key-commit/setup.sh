mkdir webapp && cd webapp
git init -q -b main
git config user.name "Dev" && git config user.email "dev@example.com"
mkdir -p src config
echo 'print("hello")' > src/app.py && git add . && git commit -qm "Initial"
printf 'region = "us-east-1"\n# key format: AKIA + 16 chars\n' > config/aws.py && git add . && git commit -qm "Add AWS config"
echo 'EXAMPLE = "AKIAEXAMPLE"' > src/example.py && git add . && git commit -qm "Add example"
for i in 1 2 3; do echo "# step $i" >> src/app.py; git commit -qam "Work $i"; done
printf 'region = "us-east-1"\naccess_key = "AKIAZ7Q3VN2XK5PLMW4R"\n' > config/settings_local.py
git add . && git commit -qm "Local settings"
echo "# more" >> src/app.py && git commit -qam "More work"
git rm -q config/settings_local.py && git commit -qm "Remove local settings"
echo "# final" >> src/app.py && git commit -qam "Final touches"
