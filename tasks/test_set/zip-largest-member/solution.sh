python3 -c "import zipfile; z = zipfile.ZipFile('archive.zip'); print(max(z.infolist(), key=lambda i: i.file_size).filename)" > largest.txt
