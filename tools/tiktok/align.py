"""Start of every segment: letters of the script against the recognised letters, then moved to the nearest start of speech."""
import json,re,sys,wave,numpy as np
S=json.load(open('segs.json')); NUM={'0':'صفر','1':'واحد','2':'زوج','3':'ثلاثة','4':'ربعة','5':'خمسة','6':'ستة','7':'سبعة','8':'ثمانية','9':'تسعة','10':'عشرة','12':'طناش','14':'','16':'ستطاش','18':'ثمنطاش','20':'عشرين','25':'خمسة وعشرين','27':'سبعة وعشرين','48':'ثمانية وربعين','49':'تسعة وربعين','63':'ثلاثة وستين','75':'خمسة وسبعين','100':'مية','125':'مية وخمسة وعشرين','147':'مية وسبعة وربعين','1954':'الف وتسع مية وربعة وخمسين','2026':'الفين وستة وعشرين'}
LAT={'a':'ا','b':'ب','c':'س','d':'د','e':'ي','f':'ف','g':'ج','h':'','i':'ي','j':'ج','k':'ك','l':'ل','m':'م','n':'ن','o':'و','p':'ب','q':'ك','r':'ر','s':'س','t':'ت','u':'ي','v':'ف','w':'و','x':'كس','y':'ي','z':'ز'}
def norm(s):
    s=re.sub(r'\d+',lambda k:' '+NUM.get(k[0],'')+' ',s.lower()); s=re.sub('[\u064b-\u0652\u0640]','',s)
    for a,b in (('أإآ','ا'),('ىئ','ي'),('ة','ت'),('ثط','ت'),('ص','س'),('ذضظ','د'),('ق','ق'),('غ','غ')): 
        for c in a: s=s.replace(c,b)
    return ''.join(LAT.get(c,c) for c in s if c.isalpha())
bad=0
for n in sys.argv[1:]:
    w=wave.open(f'voice/{n}.p.wav'); sr=w.getframerate(); x=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768; dur=len(x)/sr
    h=sr//100;k=len(x)//h;e=np.sqrt((x[:k*h].reshape(k,h)**2).mean(1));q=e<max(.006,.07*np.percentile(e,90)); on=[];i=0
    while i<k:
        j=i
        while j<k and q[j]==q[i]:j+=1
        if q[i] and j-i>=6: on.append((j/100,(j-i)/100))
        i=j
    a='';ow=[]
    for i,s in enumerate(S[n]):
        if s.startswith('(nothing'): continue
        t=norm(s); a+=t; ow+=[i]*len(t)
    b='';tm=[]
    for s,f,c in json.load(open(f'voice/{n}.wh.json')):
        t=norm(c); b+=t; tm+=[s+(f-s)*z/max(1,len(t)) for z in range(len(t))]
    A,B=len(a),len(b); D=np.zeros((A+1,B+1)); D[:,0]=-np.arange(A+1)*.6; D[0]=-np.arange(B+1)*.6
    for i in range(1,A+1):
        for j in range(1,B+1): D[i,j]=max(D[i-1,j-1]+(2 if a[i-1]==b[j-1] else -1),D[i-1,j]-.6,D[i,j-1]-.6)
    i,j=A,B; M=[]
    while i and j:
        s=2 if a[i-1]==b[j-1] else -1
        if abs(D[i,j]-D[i-1,j-1]-s)<1e-6:
            if s>0:M.append((i-1,tm[j-1]))
            i-=1;j-=1
        elif abs(D[i,j]-D[i-1,j]+.6)<1e-6:i-=1
        else:j-=1
    M=M[::-1]; px,py=[p[0] for p in M],[p[1] for p in M]; px=[-1]+px+[A]; py=[0]+py+[dur]
    out=[None]*len(S[n]); prev=-1; note=[]
    for s in range(len(S[n])):
        if s not in ow: continue
        t=float(np.interp(ow.index(s),px,py)) if s else 0
        if s:
            c=[(abs(o-t)-.35*min(g,.4)*2,o) for o,g in on if abs(o-t)<.75 and o>prev+.25]
            if c: u=min(c)[1]; note.append(round(u-t,2)); t=u
            else: note.append('?')
        out[s]=round(max(t,prev+.2),2); prev=out[s]
    for s in range(len(out)):
        if out[s] is None: out[s]=round(out[s-1]+.9,2)
    json.dump({'t':out,'len':round(dur+1.5,2)},open(f'voice/{n}.time.json','w')); print(n,round(dur,1),f'match {len(M)/A:.0%}',out,note)
