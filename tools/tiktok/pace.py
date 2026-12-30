"""Shortens long pauses, then sets an even speed. Writes voice/N.p.wav"""
import sys,wave,numpy as np,subprocess
for n in sys.argv[1:]:
    w=wave.open(f'voice/{n}.wav'); sr=w.getframerate(); x=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768
    h=sr//100; k=len(x)//h; e=np.sqrt((x[:k*h].reshape(k,h)**2).mean(1)); q=e<max(.006,.06*np.percentile(e,90))
    out=[];i=0
    while i<k:
        j=i
        while j<k and q[j]==q[i]: j+=1
        seg=x[i*h:j*h]
        if q[i]:
            m=.12 if i==0 or j==k else .38
            if len(seg)>m*sr:
                a=int(m*sr/2); f=np.linspace(1,0,h*2); l,r=seg[:a].copy(),seg[-a:].copy(); l[-2*h:]*=f; r[:2*h]*=f[::-1]; seg=np.concatenate([l,r])
        out.append(seg); i=j
    y=np.concatenate(out); d0,d1=len(x)/sr,len(y)/sr; ch=len(open(n+'.txt').read()); cps=ch/d1
    t=float(np.clip(11.8/cps,1,1.22))
    wo=wave.open(f'voice/{n}.t.wav','wb'); wo.setnchannels(1);wo.setsampwidth(2);wo.setframerate(sr);wo.writeframes((y*32767).astype('<i2').tobytes());wo.close()
    subprocess.run(['ffmpeg','-v','error','-y','-i',f'voice/{n}.t.wav','-af',f'atempo={t:.3f}',f'voice/{n}.p.wav'],check=True)
    print(n,f'{d0:.1f} -> {d1:.1f} -> {d1/t:.1f}s  letters/s {cps:.1f} speed {t:.2f}')
