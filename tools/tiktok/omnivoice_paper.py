"""paper.py SENTENCES.json OUTDIR [numbers] [seed]: one recording for each sentence, all in the voice of ref8.wav (invented by the model, seed 14)"""
import sys,json,os,time,torch,soundfile as sf
torch.set_num_threads(4)
from omnivoice import OmniVoice
S=json.load(open(sys.argv[1]));O=sys.argv[2];os.makedirs(O,exist_ok=True)
todo=[int(x) for x in sys.argv[3].split(',')] if len(sys.argv)>3 and sys.argv[3] else [i for i in range(len(S)) if not os.path.exists(f'{O}/{i}.wav')]
seed=int(sys.argv[4]) if len(sys.argv)>4 else 14
m=OmniVoice.from_pretrained('w',device_map='cpu',dtype=torch.bfloat16)
p=m.create_voice_clone_prompt(ref_audio='ref8.wav',ref_text='محمد حبس الجري بعد شوية، وصاحبو سمير كمل. علاش؟ العضلة باش تخدم، تحتاج الطاقة.')
for i in todo:
    torch.manual_seed(seed+i);t=time.time();a=m.generate(text=S[i],language='arq',voice_clone_prompt=p)[0];sf.write(f'{O}/{i}.wav',a.astype('float32'),24000);print(i,round(len(a)/24000,1),'s in',round(time.time()-t),flush=True)
print('DONE',flush=True)
