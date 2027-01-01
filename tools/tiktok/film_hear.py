import sys,subprocess,numpy as np
from faster_whisper import WhisperModel
m=WhisperModel('../whm',device='cpu',compute_type='int8',cpu_threads=2)
x=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',sys.argv[1],'-vn','-ar','16000','-ac','1','-f','f32le','-'],capture_output=True).stdout,'<f4')
s,_=m.transcribe(x,language='ar',beam_size=3,temperature=0,condition_on_previous_text=False,initial_prompt='درس بالدارجة الجزائرية.')
print('##',' / '.join(q.text.strip() for q in s))
