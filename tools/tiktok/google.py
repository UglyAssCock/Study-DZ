"""google.py split ID parts | cut ID: a paper of ../ov/ID.json with a Google voice. split writes g_ID_a.txt … (equal parts, whole sentences); after say.py, cut aligns and writes every sentence to ../ov/g_ID/i.wav"""
import sys,json,os,re,wave,shutil,subprocess,numpy as np
do,ID=sys.argv[1:3];S=json.load(open(f'../ov/{ID}.json'));PL=f'g_{ID}.parts.json'
if do=='split':
    k=int(sys.argv[3]);tot=sum(map(len,S));P=[[] for _ in range(k)];c=0
    for i,s in enumerate(S): P[min(k-1,int((c+len(s)/2)*k/tot))].append(i);c+=len(s)
    json.dump(P,open(PL,'w'))
    for q,p in zip('abcdefg',P): open(f'g_{ID}_{q}.txt','w').write('\n'.join(re.sub('[\u064b-\u0652]','',S[i]) for i in p)+'\n');print(q,p[0],p[-1],sum(len(S[i]) for i in p))
else:
    P=json.load(open(PL));N=[f'g_{ID}_{q}' for q,_ in zip('abcdefg',P)];g=json.load(open('segs.json'))
    for n,p in zip(N,P): g[n]=[S[i] for i in p];shutil.copy(f'voice/{n}.wav',f'voice/{n}.p.wav')
    json.dump(g,open('segs.json','w'),ensure_ascii=False)
    for c in (['../wh/bin/python','wh.py'],['python3','align.py']): subprocess.run(c+N,check=True)
    os.makedirs(f'../ov/g_{ID}',exist_ok=True)
    for n,p in zip(N,P):
        o=subprocess.run(['ffmpeg','-hide_banner','-i',f'voice/{n}.wav','-af','silencedetect=-38dB:d=0.1','-f','null','-'],capture_output=True,text=True).stderr;G=[(float(a),float(b)) for a,b in re.findall(r'silence_end: ([\d.]+) \| silence_duration: ([\d.]+)',o)]
        d=json.load(open(f'voice/{n}.time.json'))
        for j in range(1,len(p)):  # the cut goes to the longest real pause near by
            q=[g for g in G if abs(g[0]-d['t'][j])<1.1 and g[0]>d['t'][j-1]+.3]
            if q: d['t'][j]=max(q,key=lambda g:g[1]-.25*abs(g[0]-d['t'][j]))[0]
            else: print('NO PAUSE before',p[j])
        json.dump(d,open(f'voice/{n}.time.json','w'))
        t=json.load(open(f'voice/{n}.time.json'))['t'];w=wave.open(f'voice/{n}.p.wav');sr=w.getframerate();x=w.readframes(w.getnframes());e=len(x)/2/sr
        for j,i in enumerate(p):
            a=max(0,t[j]-.06);b=t[j+1]-.06 if j+1<len(p) else e
            o=wave.open(f'../ov/g_{ID}/{i}.wav','wb');o.setnchannels(1);o.setsampwidth(2);o.setframerate(sr);o.writeframes(x[int(a*sr)*2:int(b*sr)*2]);o.close()
        os.remove(f'voice/{n}.p.wav')
