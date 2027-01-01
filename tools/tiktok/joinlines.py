"""joinlines.py ID DIR 'n,n,…'(sentences in every board): joins DIR/0.wav… into voice/ID.p.wav and writes the exact times"""
import sys,os,json,wave,subprocess,numpy as np
ID,D=sys.argv[1:3];C=[int(x) for x in sys.argv[3].split(',')];n=sum(C);V=float(os.environ.get('CPS',0));S=json.load(open(f'../ov/{ID}.json'));import re;first={sum(C[:i]) for i in range(len(C))};sr=24000;out=[np.zeros(int(.12*sr))];at=.12;t=[]
for i in range(n):
    sp=1.05
    for go in (0,1):  # CPS=12.5: every sentence at most that many letters a second
        x=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'{D}/{i}.wav','-af',f'atempo={sp:.3f}','-ar',str(sr),'-ac','1','-f','f32le','-'],capture_output=True,check=True).stdout,'<f4').astype(float)
        if go or not V: break
        q=np.abs(x);v=np.where(q>.04)[0];d=(v[-1]-v[0])/sr*1.05;sp=float(np.clip(V*d/len(re.sub('[\u064b-\u0652]','',S[i])),.86,1))
    h=240;e=np.sqrt((x[:len(x)//h*h].reshape(-1,h)**2).mean(1));v=np.where(e>.05*np.percentile(e,90))[0];x=x[max(0,v[0]-4)*h:(v[-1]+9)*h].copy()
    x*=.09/np.sqrt((x**2).mean());f=np.linspace(0,1,h);x[:h]*=f;x[-h:]*=f[::-1]
    if i: g=.6 if i in first else .3;out.append(np.zeros(int(g*sr)));at+=int(g*sr)/sr
    t.append(round(at,2) if i else 0);out.append(x);at+=len(x)/sr
y=np.concatenate(out);print('peak',abs(y).max());y=np.tanh(y/.9)*.9 if abs(y).max()>.9 else y
w=wave.open(f'voice/{ID}.p.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes((y*32767).astype('<i2').tobytes());w.close()
L=round(at+2.6,2);open(f'papers_js/{ID}.times.js','w').write('var FT='+json.dumps({'t':t,'len':L}));print(L,len(t),t)
