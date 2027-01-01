# next.sh: ends when a film that is not in seen.txt is finished, or a program stopped
cd /tmp/claude-0/s/958958606455/scratchpad/ov; touch seen.txt
while :; do for f in bem*/filmed; do i=${f%/filmed}; grep -qx $i seen.txt || { echo $i >> seen.txt; echo "FILM $i"; tail -2 ../tiktok/$i.film.log; cat $i/final.txt | grep '??'; tail -3 auto.log; exit; }; done
pgrep -f "serve.py$" > /dev/null || { [ -e $PWD/alldone ] || echo RECORDER STOPPED; exit; }; pgrep -f "filmall.sh$" >/dev/null || { echo FILMER STOPPED; exit; }; sleep 10; done
