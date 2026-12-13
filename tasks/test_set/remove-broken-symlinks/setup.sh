mkdir -p site/a/b site/c shared
echo hi > site/a/file.txt
echo data > shared/data.txt
ln -s file.txt site/a/ok_link
ln -s ../../../shared/data.txt site/a/b/to_shared
ln -s missing.txt site/a/dangling
ln -s ../a site/c/dir_link
ln -s dangling site/a/chain_to_dangling
ln -s ok_link site/a/chain_ok
ln -s /nonexistent/path site/c/absolute_broken
ln -s ../../gone site/a/b/gone_link
ln -s self_loop site/c/self_loop
