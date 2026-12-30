import sys
from faster_whisper import WhisperModel
import json,subprocess,numpy as np
m=WhisperModel('../whm',device='cpu',compute_type='int8',cpu_threads=1)
for n in sys.argv[1:]:
    s,_=m.transcribe(np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'voice/{n}.p.wav','-ar','16000','-ac','1','-f','f32le','-'],capture_output=True).stdout,'<f4'),language='ar',word_timestamps=True,beam_size=1,condition_on_previous_text=False,vad_filter=False,temperature=0,initial_prompt='درس بالدارجة الجزائرية.')
    W=[[round(w.start,2),round(w.end,2),w.word.strip()] for x in s for w in x.words]; json.dump(W,open(f'voice/{n}.wh.json','w'),ensure_ascii=False)
    t='';l=0
    for a,b,c in W:
        if a-l>6: t+=f' [{a:.0f}]'; l=a
        t+=' '+c
    print('##',n,t,flush=True)
