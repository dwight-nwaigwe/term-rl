mkdir lib
cat > lib/pages.py <<'EOF'
def paginate(items, page, per_page):
    '''Return the items on page `page` (1-based), per_page items per page.'''
    start = page * per_page
    end = start + per_page + 1
    return items[start:end]
EOF
