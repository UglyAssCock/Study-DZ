# wordsin.py LANG files…: what is heard in this language, two ways
import sys,subprocess,numpy as np
from faster_whisper import WhisperModel
m=WhisperModel('../whm',device='cpu',compute_type='int8',cpu_threads=4)
def au(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-f','f32le','-ac','1','-ar','16000','-'],capture_output=True).stdout,np.float32)
for f in sys.argv[2:]:
    for b in (1,5): print(f,b,' '.join(s.text for s in m.transcribe(au(f),language=sys.argv[1],beam_size=b)[0]))
