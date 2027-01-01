# heard.sh ID n,n folders…: waits for these takes and writes what is heard in each, in the sentence's own language
cd /tmp/claude-0/s/958958606455/scratchpad/ov; I=$1; N=$2; L=${N##*,}; shift 2
for d in "$@"; do until [ -e $I.$d/$L.wav ]; do pgrep -f "serve.py$" >/dev/null || { echo RECORDER STOPPED; exit; }; sleep 5; done; done; sleep 1
for d in "$@"; do echo "== $d"; for k in 0 1 2 3; do ../wh/bin/python check.py $I.json $I.$d $k 4 $N 2>/dev/null; done; done
