"""gcut.py ID part…: cuts a Google recording into the sentences of ../ov/ID.json. Every piece between two pauses is heard alone, then the best
assignment of pieces to sentences is computed; words read out before the start or added between two sentences are left out. Writes ../ov/g_ID/i.wav"""
import sys,json,re,subprocess,difflib,os,wave,numpy as np
U=['صفر','واحد','زوج','ثلاثة','ربعة','خمسة','ستة','سبعة','ثمنية','تسعة','عشرة','حداش','طناش','ثلطاش','ربعطاش','خمسطاش','ستطاش','سبعطاش','ثمنطاش','تسعطاش'];D=['','','عشرين','ثلاثين','ربعين','خمسين','ستين','سبعين','ثمانين','تسعين']
def nw(n):
    if n<20: return U[n]
    if n<100: return (({2:'ثنين'}.get(n%10,U[n%10])+' و') if n%10 else '')+D[n//10]
    if n<1000: return {1:'مية',2:'ميتين'}.get(n//100,U[n//100].rstrip('ة')+' مية')+(' و'+nw(n%100) if n%100 else '')
    if n<10**6: return {1:'الف',2:'الفين'}.get(n//1000,nw(n//1000)+' الف')+(' و'+nw(n%1000) if n%1000 else '')
    return ''
L={'a':'ا','b':'بي','c':'سي','d':'دي','e':'او','f':'اف','g':'جي','h':'اش','i':'اي','m':'ام','n':'ان','o':'او','p':'بي','r':'ار','s':'اس','t':'تي','x':'اكس','y':'اقراك','z':'زاد'}
def norm(s):
    s=re.sub(r'(\d)[ ,.\u00a0](\d{3})(?!\d)',r'\1\2',s);s=re.sub(r'(\d)[.,](\d)',r'\1 فاصل \2',s);s=re.sub(r'\d+',lambda k:' '+nw(int(k[0]))+' ',s).replace('%','بالمية');s=re.sub('[\u064b-\u0652\u0640]','',s);s=re.sub('[A-Za-z]',lambda k:L.get(k[0].lower(),k[0].lower()),s)
    for a,b in (('أإآى','ا'),('ئ','ي'),('ة','ت'),('ثط','ت'),('ص','س'),('ذضظ','د'),('قخ','غ'),('ز','ج')):
        for c in a:s=s.replace(c,b)
    return ''.join(c for c in s if c.isalnum())
def main():
    from faster_whisper import WhisperModel
    ID=sys.argv[1];S=json.load(open(f'../ov/{ID}.json'));P=json.load(open(f'g_{ID}.parts.json'));m=WhisperModel('../whm',device='cpu',compute_type='int8',cpu_threads=1);os.makedirs(f'../ov/g_{ID}',exist_ok=True)
    for q in sys.argv[2:]:
        p=P['abcdefg'.index(q)];F=f'voice/g_{ID}_{q}.raw.wav';F=F if os.path.exists(F) else f'voice/g_{ID}_{q}.wav';w=wave.open(F);sr=w.getframerate();x=np.frombuffer(w.readframes(w.getnframes()),'<i2');T=len(x)/sr
        h=sr//100;k=len(x)//h;e=np.sqrt((x[:k*h].reshape(k,h).astype(float)**2).mean(1))/32768;quiet=e<max(.006,.06*np.percentile(e,90));cut=[0];i=0
        while i<k:
            j=i
            while j<k and quiet[j]==quiet[i]: j+=1
            if quiet[i] and j-i>=14 and i: cut.append((j-6)/100 if j<k else T)
            i=j
        if T-cut[-1]>.3: cut.append(T)
        # very short pieces belong to the next one
        C=[(a,b) for a,b in zip(cut,cut[1:]) if b-a>.15];txt=[]
        for a,b in C:
            y=x[int(a*sr):int(b*sr)].astype('f4')/32768;y=np.interp(np.arange(0,len(y),sr/16000),np.arange(len(y)),y).astype('f4')
            s,_=m.transcribe(y,language='ar',beam_size=2,temperature=0,condition_on_previous_text=False,initial_prompt='درس بالدارجة الجزائرية.',max_new_tokens=60);txt.append(' '.join(z.text.strip() for z in s))
        N=[norm(t) for t in txt];n=len(C);M=len(p);A=[norm(S[i]) for i in p];B=-1e9;f=np.full((M+1,n+1),B);back={};f[0]=0
        for s in range(1,M+1):
            for j in range(1,n+1):
                if s and f[s][j-1]-4>f[s][j]: f[s][j]=f[s][j-1]-4;back[s,j]=('skip',)
                t=''
                for i in range(j-1,max(-1,j-9),-1):
                    t=N[i]+t
                    if f[s-1][i]>B/2 and len(t)<3*len(A[s-1])+8:
                        v=f[s-1][i]+difflib.SequenceMatcher(None,A[s-1],t,autojunk=False).ratio()*len(A[s-1])*2-.5*len(A[s-1])-.2*max(0,len(t)-len(A[s-1]))
                        if v>f[s][j]: f[s][j]=v;back[s,j]=('take',i)
        s=M;j=int(np.argmax(f[M]));R=[]
        while s:
            b=back[s,j]
            if b[0]=='skip': j-=1
            else: R.append((s-1,b[1],j));j=b[1];s-=1
        for s,a,b in R[::-1]:
            t=' '.join(txt[a:b]);r=difflib.SequenceMatcher(None,A[s],norm(t),autojunk=False).ratio();y=x[int(C[a][0]*sr):int(C[b-1][1]*sr)]
            o=wave.open(f'../ov/g_{ID}/{p[s]}.wav','wb');o.setnchannels(1);o.setsampwidth(2);o.setframerate(sr);o.writeframes(y.tobytes());o.close()
            print(f'{p[s]:02d} {r:.2f} {C[a][0]:.1f}-{C[b-1][1]:.1f} {len(S[p[s]])/(C[b-1][1]-C[a][0]):.0f}/s | {S[p[s]]} | {t}',flush=True)
        print('LEFT OUT',q,[t for i,t in enumerate(txt) if not any(a<=i<b for _,a,b in R)][-4:],flush=True)
main()
