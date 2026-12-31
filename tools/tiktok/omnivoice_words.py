import sys,numpy as np,subprocess
from faster_whisper import WhisperModel
m=WhisperModel('../whm',device='cpu',compute_type='int8',cpu_threads=4);T=m.hf_tokenizer
dig=[i for i in range(50257) if any(c.isdigit() for c in T.decode([i]))]
dig+=[i for i in range(50257) if T.id_to_token(i) and any(a in T.id_to_token(i) for a in ['Ù'+c for c in 'łŃ¡¢£¤¥¦§¨©ł']) or T.id_to_token(i) in list('łŃ¡¢£¤¥¦§¨©')]
for f in sys.argv[1:]:
    x=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ar','16000','-ac','1','-f','f32le','-'],capture_output=True).stdout,'<f4')
    for b in (1,5):
        s,_=m.transcribe(x,language='ar',beam_size=b,temperature=0,suppress_tokens=[-1]+dig,initial_prompt='السنة مكتوبة بالحروف.');print(f,b,' '.join(q.text for q in s),flush=True)
