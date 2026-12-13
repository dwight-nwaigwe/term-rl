cd app && c=$(git rev-list -n 1 HEAD -- config/app.example.ini) && git checkout -q "$c~1" -- config/app.example.ini && git commit -qm "Restore config/app.example.ini"
