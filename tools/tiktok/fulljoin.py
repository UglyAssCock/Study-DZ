"""Joins the seven recordings (voice/full_X.p.wav) and their times into voice/full.p.wav and fulltimes.js; prints the lists for sound.py"""
import wave,json,sys,numpy as np
P=sys.argv[1] if len(sys.argv)>1 else 'full'
t=[];out=[];at=0
import os
for k in 'abcdefg':
    if not os.path.exists(f'voice/{P}_{k}.p.wav'): continue
    w=wave.open(f'voice/{P}_{k}.p.wav'); sr=w.getframerate(); x=np.frombuffer(w.readframes(w.getnframes()),'<i2'); T=json.load(open(f'voice/{P}_{k}.time.json'))['t']
    t+=[round(at+v,2) for v in T]; gap=np.zeros(int(.45*sr),'<i2'); out+=[x,gap]; at+=(len(x)+len(gap))/sr
y=np.concatenate(out); w=wave.open(f'voice/{P}.p.wav','wb'); w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes(y.tobytes());w.close()
L=round(at+2.5,2); open('fulltimes.js' if P=='full' else f'papers_js/{P}.times.js','w').write('var FT='+json.dumps({'t':t,'len':L})); print(L,len(t))
