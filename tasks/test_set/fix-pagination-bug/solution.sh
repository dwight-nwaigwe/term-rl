sed -i 's/start = page \* per_page/start = (page - 1) * per_page/; s/end = start + per_page + 1/end = start + per_page/' lib/pages.py
