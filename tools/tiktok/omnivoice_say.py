import time,torch,soundfile as sf
torch.set_num_threads(4)
from omnivoice import OmniVoice
t=time.time(); m=OmniVoice.from_pretrained('w',device_map='cpu',dtype=torch.bfloat16); print('load',round(time.time()-t),flush=True)
T=open('t.txt').read()
for s,i in ((1,'female, young adult'),(2,'female, young adult, high pitch'),(3,'female, young adult, moderate pitch'),(4,'female, middle-aged')):
    torch.manual_seed(s); t=time.time()
    a=m.generate(text=T,language='arq',instruct=i)[0]; sf.write(f'v{s}.wav',a.astype('float32'),24000); print(s,i,round(len(a)/24000,1),'s in',round(time.time()-t),flush=True)
print('DONE',flush=True)
