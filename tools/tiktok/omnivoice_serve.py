"""serve.py: one model for all; takes the names from queue.txt in order: ID.json -> ID/0.wav …; a line 'ID 3,7 21' makes numbers 3 and 7 again with seed 21. Ends at STOP."""
import json,os,time,torch,soundfile as sf
torch.set_num_threads(4)
from omnivoice import OmniVoice
m=OmniVoice.from_pretrained('w',device_map='cpu',dtype=torch.bfloat16)
p=m.create_voice_clone_prompt(ref_audio='ref8.wav',ref_text='محمد حبس الجري بعد شوية، وصاحبو سمير كمل. علاش؟ العضلة باش تخدم، تحتاج الطاقة.')
import re
def lang(t,i): return 'arq' if re.search('[\u0621-\u064a]',t) else {'f':'fr','e':'en'}[i[-1]]
n=0
while 1:
    L=[x.split() for x in open('queue.txt') if x.strip()]
    if n>=len(L): time.sleep(3);continue
    q=L[n];n+=1
    if q[0]=='STOP': break
    S=json.load(open(q[0]+'.json'));os.makedirs(q[0],exist_ok=True);seed=int(q[2]) if len(q)>2 else 14
    for i in ([int(x) for x in q[1].split(',')] if len(q)>1 else [i for i in range(len(S)) if not os.path.exists(f'{q[0]}/{i}.wav')]):
        torch.manual_seed(seed+i);t=time.time();a=m.generate(text=S[i],language=lang(S[i],q[0]),voice_clone_prompt=p)[0];sf.write(f'{q[0]}/x.tmp.wav',a.astype('float32'),24000);os.replace(f'{q[0]}/x.tmp.wav',f'{q[0]}/{i}.wav');print(q[0],i,round(len(a)/24000,1),'s in',round(time.time()-t),flush=True)
    print('READY',' '.join(q),flush=True)
