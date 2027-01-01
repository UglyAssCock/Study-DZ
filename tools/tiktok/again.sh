# again.sh: after the time limit: takes finished repairs and STOP out of the queue, then records on (run.sh starts its own checker)
cd /tmp/claude-0/s/958958606455/scratchpad/ov; pgrep -f "serve.py$" >/dev/null && { echo STILL RUNNING; exit; }; pkill -f "^python3 auto.py$"; rm -f alldone
python3 - <<'P'
import os
L=[l.strip() for l in open('queue.txt') if l.strip() and l.strip()!='STOP'];d=lambda q:len(q)==4 and all(os.path.exists(f'{q[3]}/{x}.wav') for x in q[1].split(','))
open('queue.txt','w').write('\n'.join(l for l in L if not d(l.split()))+'\n')
P
bash run.sh
