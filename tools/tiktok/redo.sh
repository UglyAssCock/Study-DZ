# redo.sh ID NAME from/n.wav …: puts these takes in, makes the film again and waits for it
cd /tmp/claude-0/s/958958606455/scratchpad/ov; I=$1; O=../for_you/tiktok/$2.mp4; shift 2
while pgrep -f "film1.sh $I " >/dev/null; do sleep 2; done
for f in "$@"; do cp $f $I/; done; rm -f $O $I/filmed; until [ -e $I/filmed ]; do sleep 3; done
grep -qx $I seen.txt || echo $I >> seen.txt; tail -1 ../tiktok/$I.film.log; ls -la $O
