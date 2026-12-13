cat > tags/tagging.py <<'EOF'
def add_tag(tag, tags=None):
    if tags is None:
        tags = []
    tag = tag.strip().lower()
    if tag not in tags:
        tags.append(tag)
    return tags
EOF
