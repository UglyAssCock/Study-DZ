# refix.sh ID n,n : waits for the two new takes of these sentences, keeps the clearer one, orders a new film
cd /tmp/claude-0/s/958958606455/scratchpad/ov; I=$1; N=$2; L=${N##*,}
until [ -e $I.v/$L.wav ]; do pgrep -f "serve.py$" >/dev/null || { echo RECORDER STOPPED; exit; }; sleep 5; done
for d in $I $I.v; do for k in 0 1 2 3; do ../wh/bin/python check.py $I.json $d $k 4 $N 2>/dev/null; done > $d.re.txt; echo "== $d"; cat $d.re.txt; done
python3 - $I <<'P'
import sys,shutil;I=sys.argv[1]
R=lambda f:{int(l.split()[0]):l.strip() for l in open(f) if l[:1].isdigit()}
a,b=R(I+'.re.txt'),R(I+'.v.re.txt');sc=lambda l:float(l.split()[1])
for k in a:
    if sc(b[k])>sc(a[k]): shutil.copy(f'{I}.v/{k}.wav',f'{I}/{k}.wav');a[k]=b[k]
F=I+'/final.txt';L=open(F).read().split('\n');n=lambda l:int(l[3:].split()[0])
open(F,'w').write('\n'.join((('?? ' if sc(a[n(l)])<.88 else '   ')+a[n(l)]) if n(l) in a else l for l in L))
P
M=$(grep -o 'study-dz[a-z0-9-]*' ../tiktok/$I.film.name 2>/dev/null); rm -f ../for_you/tiktok/$3.mp4 $I/filmed; sed -i "/^$I\$/d" seen.txt; echo "FILM ORDERED $I"
