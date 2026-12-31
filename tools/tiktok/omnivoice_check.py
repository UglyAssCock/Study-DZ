"""check.py SENTENCES.json DIR part parts: what is heard in every sentence against the text (letters alike 0-1), pitch, length"""
import sys,json,re,numpy as np,subprocess,difflib
from faster_whisper import WhisperModel
S=json.load(open(sys.argv[1]));D=sys.argv[2];k,n=int(sys.argv[3]),int(sys.argv[4])
only=[int(x) for x in sys.argv[5].split(',')] if len(sys.argv)>5 else range(len(S))
m=WhisperModel('../whm',device='cpu',compute_type='int8',cpu_threads=1)
N={'1':'واحد','2':'زوج','3':'ثلاثة','4':'ربعة','5':'خمسة','6':'ستة','7':'سبعة','9':'تسعة','10':'عشرة','8':'ثمانية','2026':'الفين وستة وعشرين'}
def norm(s):
    s=re.sub(r'\d+',lambda q:N.get(q[0],q[0]),s)
    for a,b in (('أإآ','ا'),('ىئ','ي'),('ة','ت'),('ثط','ت'),('ص','س'),('ذضظ','د'),('غ','ق')):
        for c in a:s=s.replace(c,b)
    return ''.join(c for c in s.lower() if c.isalnum())
for i in list(only)[k::n]:
    x=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'{D}/{i}.wav','-ar','16000','-ac','1','-f','f32le','-'],capture_output=True).stdout,'<f4')
    L='ar' if re.search('[\u0621-\u064a]',S[i]) else {'f':'fr','e':'en'}[sys.argv[1][-6]]
    s,_=m.transcribe(x,language=L,beam_size=2,condition_on_previous_text=False,temperature=0,initial_prompt='درس بالدارجة الجزائرية.' if L=='ar' else None);t=' '.join(q.text.strip() for q in s)
    p=[]
    for a in range(0,len(x)-800,800):
        y=x[a:a+800]
        if y.std()<.025:continue
        y=y-y.mean();c=np.correlate(y,y,'full')[799:];j=np.argmax(c[40:227])+40
        if c[j]>.4*c[0]:p.append(16000/j)
    print(f'{i:02d} {difflib.SequenceMatcher(None,norm(S[i]),norm(t),autojunk=False).ratio():.2f} pitch {np.median(p) if p else 0:.0f} {len(x)/16000:.1f}s letters/s {len(S[i])/len(x)*16000:.0f} | {S[i]} | {t}',flush=True)
