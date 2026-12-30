"""Mixes voice, a quiet tune and small sounds: sound.py ID LENGTH pops marks wins"""
import sys,wave,json,numpy as np,subprocess
src=open('/home/user/Study-DZ/tools/store/music.py').read().split("CHORDS = {")[0]
ID,L=sys.argv[1],float(sys.argv[2]); exec(src)
N=int(L*RATE); bed,fx=(np.zeros((N+RATE*3,2)) for _ in 'ab')
raw=subprocess.run(['ffmpeg','-v','error','-i',(f'voice/{ID}.p.wav' if len(sys.argv)>6 else f'voice/{ID}.wav'),'-ar',str(RATE),'-ac','1','-af','highpass=f=70,acompressor=threshold=-20dB:ratio=2.5:attack=8:release=120','-f','f32le','-'],capture_output=True).stdout
v=np.frombuffer(raw,'<f4').astype(float); v=np.pad(v,(0,max(0,N-len(v))))[:N]
CH=[('G3','B3','D4','G2'),('G3','B3','E4','E2'),('G3','C4','E4','C2'),('F#3','A3','D4','D2')]
T=[0,2,1,2,0,2,1,2]; b=.6
for k in range(int(L/(4*b))+1):
    c=CH[k%4]; at=k*4*b
    put(bed,at,pad(c[:3],4*b+.1),.03); put(bed,at,bass(hz(c[3])*(2 if c[3]!='G2' else 1),.5),.22); put(bed,at+2*b,bass(hz(c[3])*(2 if c[3]!='G2' else 1),.4),.16)
    for i,n in enumerate(T): x=c[n]; put(bed,at+i*b/2,pluck(hz(x[:-1]+str(int(x[-1])+1)),.9,.6),.13,-.4 if i%2 else .4)
    for i in range(8): put(bed,at+i*b/2,noise(6500,14000,.02,.06),.05 if i%2 else .025,.3)
    for i in (1,3): put(bed,at+i*b,tek(),.12,.2)
def smooth(x,w):
    c=np.cumsum(np.pad(x,(w//2+1,w-w//2)));return (c[w:]-c[:-w])[:len(x)]/w
g=lambda i:[float(x) for x in sys.argv[i].split(',') if x]
for t in g(3): put(fx,t,pluck(hz('D6'),.3,.4),.10)
for t in g(4): put(fx,t,whoosh(.45),.10)
for t in g(5):
    for i,n in enumerate(['G5','B5','D6','G6']): put(fx,t+i*.07,pluck(hz(n),1.0),.15,(i-1.5)*.25)
bed,fx=bed[:N],fx[:N]
w=int(.05*RATE); env=np.sqrt(np.maximum(smooth(v**2,w),0)); r=np.sqrt(np.mean(v[np.abs(v)>.02]**2))
hop=RATE//30; json.dump([round(float(min(1,x/(1.6*r))),3) for x in env[::hop]],open(f'{ID}.loud.json','w'))
sm=int(.35*RATE); talk=smooth(np.clip(env/(.4*r),0,1),sm)
bed*=(.11*r/.12)*(1.7-.7*talk)[:,None]/max(1e-9,np.sqrt(np.mean(bed**2)))*.12
mix=v[:,None]+bed+fx*r*2.2
mix[-int(.8*RATE):]*=np.linspace(1,0,int(.8*RATE))[:,None]
mix=np.tanh(mix/np.abs(mix).max()*1.1)
with wave.open(f'{ID}.mix.wav','wb') as f: f.setnchannels(2);f.setsampwidth(2);f.setframerate(RATE);f.writeframes((mix*.85/np.abs(mix).max()*32767).astype('<i2').tobytes())
print(ID,'voice over music dB',round(20*np.log10(r/np.sqrt(np.mean((bed*(talk>.8)[:,None])**2)/max(.01,(talk>.8).mean()))),1))
