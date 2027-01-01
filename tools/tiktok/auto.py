"""auto.py: listens to every finished paper of order.txt; doubtful sentences are recorded again in ID.alt, the clearer one stays"""
import json,os,shutil,subprocess,time,glob
def ck(i,d,nums):
    P=[subprocess.Popen(['../wh/bin/python','check.py',i+'.json',d,str(k),'4']+([nums] if nums else []),stdout=open(f'{d}/c{k}.txt','w'),stderr=open(f'{d}/e{k}.txt','w')) for k in range(4)]
    [p.wait() for p in P];r={}
    for k in range(4):
        for l in open(f'{d}/c{k}.txt'):
            if l[:1].isdigit(): r[int(l.split()[0])]=l.strip()
    return r
sc=lambda l:float(l.split()[1])
year=lambda i,l:i[3:7] in l.split('|')[-1]  # the first sentence: the year must be heard
while 1:
    for i in open('order.txt').read().split():
        S=json.load(open(i+'.json'));n=len(S);A=i+'.alt';C=i+'/check.json'
        if not all(os.path.exists(f'{i}/{k}.wav') for k in range(n)): continue
        if not os.path.exists(C):
            r=ck(i,i,'');bad=[k for k in r if sc(r[k])<.9 and k not in (0,1,n-2,n-1) or k==0 and not year(i,r[k])];json.dump(r,open(C,'w'),ensure_ascii=False)
            open(i+'/bad','w').write(','.join(map(str,bad)));print('LISTENED',i,'again:',bad,flush=True)
            if bad: open('queue.txt','a').write(f"{i} {','.join(map(str,bad))} 21 {A}\n")
        b=[int(x) for x in open(i+'/bad').read().split(',') if x]
        if os.path.exists(i+'/final.txt') or not all(os.path.exists(f'{A}/{k}.wav') for k in b): continue
        r={int(k):v for k,v in json.load(open(C)).items()}
        if b:
            for k,l in ck(i,A,','.join(map(str,b))).items():
                if (year(i,l) if k==0 else sc(l)>sc(r[k])): shutil.copy(f'{A}/{k}.wav',f'{i}/{k}.wav');r[k]=l
        open(i+'/final.txt','w').write('\n'.join(('?? ' if sc(r[k])<.88 else '   ')+r[k] for k in sorted(r)));print('CHECKED',i,'doubtful',sum(sc(x)<.88 for x in r.values()),flush=True)
    if all(os.path.exists(i+'/final.txt') for i in open('order.txt').read().split()): open('queue.txt','a').write('STOP\n');open('alldone','w').close();print('ALL CHECKED',flush=True);break
    time.sleep(20)
