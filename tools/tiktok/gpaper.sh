# gpaper.sh ID PARTS [VOICE] [MODEL]: records a paper with a Google voice, cuts the read-out instruction and the sentences, hears them
cd /tmp/claude-0/s/958958606455/scratchpad/tiktok; I=$1; K=$2; V=${3:-Aoede}; M=${4:-gemini-3.8-flash-tts}; L=$(echo abcdefg | cut -c1-$K | fold -w1)
node sents.js $I; [ -e g_$I.parts.json ] || python3 google.py split $I $K; c=0
for q in $L; do [ -s voice/g_${I}_$q.wav ] || { CLEAR=1 timeout 300 python3 say.py g_${I}_$q $V $M > voice/g_${I}_$q.log 2>&1 & c=$((c+1)); [ $((c%3)) = 0 ] && sleep 62; }; done; wait
for q in $L; do [ -s voice/g_${I}_$q.wav ] || { echo MISSING $q; grep -o 'quotaId[^,]*\|"message": "[^"]*' voice/g_${I}_$q.log | head -3; X=1; }; done; [ -z "$X" ] || exit 1
for q in $L; do [ -e voice/g_${I}_$q.raw.wav ] || ../wh/bin/python headcut.py g_${I}_$q & done; wait
python3 google.py cut $I | grep -v '^##'; cd ../ov; mkdir -p gc; for k in 0 1 2 3; do ../wh/bin/python check.py $I.json g_$I $k 4 > gc/c$k & done; wait; sort gc/c0 gc/c1 gc/c2 gc/c3 > g_$I.txt; echo; grep -v '^.. 0\.9\|^.. 1\.0' g_$I.txt | cut -c1-260
