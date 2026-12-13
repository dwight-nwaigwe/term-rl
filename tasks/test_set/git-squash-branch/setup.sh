mkdir shop && cd shop
git init -q -b main
git config user.name "Dev" && git config user.email "dev@example.com"
printf 'def list_items():\n    return []\n' > shop.py
git add . && git commit -qm "Initial shop"
printf '# Shop\n' > README.md && git add . && git commit -qm "Add README"
git checkout -q -b feature/search
printf 'def search(q):\n    pass\n' > search.py && git add . && git commit -qm "wip"
printf 'def search(q):\n    return [i for i in []]\n' > search.py && git commit -qam "wip 2"
printf 'def search(q):\n    return [i for i in [] if q in i]\n' > search.py && git commit -qam "fix"
printf '# Shop\n\nSearch with search(q).\n' > README.md && git commit -qam "docs wip"
git checkout -q main
