# ck.sh ID [numbers]: what the checker hears, in 4 parts; first the doubtful ones
cd "$(dirname "$0")"; for k in 0 1 2 3; do ../wh/bin/python check.py $1.json $1 $k 4 $2 > $1/c$k.txt & done; wait; sort $1/c?.txt | grep -E '^[0-9]' > $1/check.txt; awk '{print ($2<0.86?"??":"  "),$0}' $1/check.txt | sed 's/pitch //;s/letters.s //'
