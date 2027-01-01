# see.sh ID: what was heard, and the year proved in words; then look at look/ID.film.png
cd /tmp/claude-0/s/958958606455/scratchpad/ov; cut -d'|' -f2- $1/final.txt | paste <(cut -c1-10 $1/final.txt) -; ../wh/bin/python words.py $1/0.wav; tail -1 ../tiktok/$1.film.log; tail -2 auto.log; df -h /tmp | tail -1
