# films every checked paper, one after another
cd /tmp/claude-0/s/958958606455/scratchpad/tiktok
declare -A N=([p]=physics [h]=history-geography [c]=civics [i]=islamic [a]=arabic [f]=french [e]=english [m]=maths [s]=science)
while :; do for i in $(cat ../ov/order.txt); do s=${i: -1}; y=${i:3:4}; O=study-dz-bem-$y-${N[$s]}
 if [ -e ../ov/$i/final.txt ] && [ ! -e ../ov/$i/filmed ] && [ ! -e ../for_you/tiktok/$O.mp4 ]; then bash film1.sh $i $O > $i.film.log 2>&1 && touch ../ov/$i/filmed && echo FILMED $i $(tail -1 $i.film.log) "$(grep -o 'I:.*LUFS' $i.film.log)" || { echo FAILED $i; tail -3 $i.film.log; touch ../ov/$i/filmed; }; fi; done; W=0; for i in $(cat ../ov/order.txt); do [ -e ../ov/$i/filmed ] || W=1; done; [ -e ../ov/alldone ] && [ $W = 0 ] && { echo ALL FILMED; exit; }; sleep 15; done
