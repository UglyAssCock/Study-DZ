"""serve.py: one model for all; takes the names from queue.txt in order: ID.json -> ID/0.wav …; a line 'ID 3,7 21' makes numbers 3 and 7 again with seed 21; a 4th word is another folder. Ends at STOP."""
import json,os,time,torch,soundfile as sf
torch.set_num_threads(4)
from omnivoice import OmniVoice
AMX='amx_bf16' in open('/proc/cpuinfo').read()  # with it bfloat16, 32 steps: 17 s a sentence; without it bfloat16 takes 270 s
m=OmniVoice.from_pretrained('w',device_map='cpu',dtype=torch.bfloat16 if AMX else torch.float32)
if not AMX:  # 8 bits spoil the words, except when down_proj and the first and last two layers stay whole: 24 s with 16 steps, 48 s with 32
    from torch.ao.quantization import quantize_dynamic,per_channel_dynamic_qconfig as pc
    torch.backends.quantized.engine='onednn';ns=[n for n,x in m.llm.named_modules() if isinstance(x,torch.nn.Linear)];Z=max(int(n.split('.')[1]) for n in ns)
    m.llm=quantize_dynamic(m.llm,{n:pc for n in ns if 'down_proj' not in n and 2<=int(n.split('.')[1])<=Z-2})
p=m.create_voice_clone_prompt(ref_audio='ref8.wav',ref_text='محمد حبس الجري بعد شوية، وصاحبو سمير كمل. علاش؟ العضلة باش تخدم، تحتاج الطاقة.')
import re
def lang(t,i): return 'arq' if re.search('[\u0621-\u064a]',t) else {'f':'fr','e':'en'}[i[-1]]
done=set()
while 1:
    L=[x.strip() for x in open('queue.txt') if x.strip()];L=sorted(dict.fromkeys(x for x in L if x not in done),key=lambda x:len(x.split())<4)  # repairs first
    if not L: time.sleep(3);continue
    done.add(L[0]);q=L[0].split()
    if q[0]=='STOP': break
    S=json.load(open(q[0]+'.json'));D=q[3] if len(q)>3 else q[0];os.makedirs(D,exist_ok=True);seed=int(q[2]) if len(q)>2 else 14
    for i in ([int(x) for x in q[1].split(',') if len(q)<4 or not os.path.exists(f'{D}/{x}.wav')] if len(q)>1 else [i for i in range(len(S)) if not os.path.exists(f'{q[0]}/{i}.wav')]):
        torch.manual_seed(seed+i);t=time.time();a=m.generate(text=S[i],language=lang(S[i],q[0]),voice_clone_prompt=p,num_step=32 if AMX or len(q)>1 else 16)[0];sf.write(f'{D}/x.tmp.wav',a.astype('float32'),24000);os.replace(f'{D}/x.tmp.wav',f'{D}/{i}.wav');print(q[0],i,round(len(a)/24000,1),'s in',round(time.time()-t),flush=True)
    print('READY',' '.join(q),flush=True)
