import sys,time,types,os,importlib.machinery
for n in ('wandb','bitsandbytes'):
    k=types.ModuleType(n); k.__spec__=importlib.machinery.ModuleSpec(n,None); sys.modules[n]=k
import soundfile as sf,torch,torchaudio,numpy as np
torch.set_num_threads(2); torch.manual_seed(7)
def load(p,*a,**k):
    x,sr=sf.read(p,dtype='float32',always_2d=True); return torch.from_numpy(x.T),sr
torchaudio.load=load
from f5_tts.infer import utils_infer as F
from habibi_tts.infer.utils_infer import infer_process
from f5_tts.model import DiT
voc=F.load_vocoder('vocos',is_local=True,local_path='m/vocos',device='cpu')
mod=F.load_model(DiT,dict(dim=1024,depth=22,heads=16,ff_mult=2,text_dim=512,conv_layers=4),'k/a.safetensors',mel_spec_type='vocos',vocab_file='k/vocab.txt',device='cpu')
name,ref,rt,steps=sys.argv[1:5]
G=['بيام ألفين وستة وعشرين، علوم! محمد حبس الجري بعد شوية، وصاحبو سمير كمل. علاش؟','العضلة باش تخدم، تحتاج الطاقة. والطاقة تجي من الجلوكوز مع الأكسجين.','سمير تنفس مليح، كيما قالو الأستاذ. ومحمد لا. نقصو الأكسجين، نقصت الطاقة، وتعب!','إذن الفرضية هي نقص الأكسجين. الموضوع مع الحل، تلقاه في ستادي ديزاد.']
t0=time.time()
for i,t in enumerate(G):
    t1=time.time(); w,sr,_=infer_process(ref,rt,t,mod,voc,nfe_step=int(steps),device='cpu',show_info=lambda *a:0); sf.write(f'k/{name}_{i}.wav',w,sr); print(name,i,round(len(w)/sr,1),'s in',round(time.time()-t1),flush=True)
print('DONE',round(time.time()-t0))
