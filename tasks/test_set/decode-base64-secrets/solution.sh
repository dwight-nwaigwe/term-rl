sed -n '/^data:/,$p' secrets.yaml | sed -n 's/^  \([A-Z_]*\): \(.*\)$/\1 \2/p' | while read -r k v; do printf '%s=%s\n' "$k" "$(printf '%s' "$v" | base64 -d)"; done > secrets.env
