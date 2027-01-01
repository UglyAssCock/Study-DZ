"""retake.py LIST.json NAME…: cuts NAME.wav into the lines of the list, hears every line (words, normal)"""
import sys,json,os,subprocess,wave,shutil
os.chdir('/tmp/claude-0/s/958958606455/scratchpad/tiktok');R=json.load(open(sys.argv[1]));N=sys.argv[2:]
for n in N: shutil.copy(f'voice/{n}.wav',f'voice/{n}.p.wav')
ps=[subprocess.Popen(['../wh/bin/python','wh.py',n],stdout=subprocess.DEVNULL) for n in N];[p.wait() for p in ps]
subprocess.run(['python3','align.py']+N,check=True)
for n in N:
    t=json.load(open(f'voice/{n}.time.json'))['t'];w=wave.open(f'voice/{n}.p.wav');sr=w.getframerate();x=w.readframes(w.getnframes());os.makedirs(f'../ov/{n}',exist_ok=True)
    for j,_ in enumerate(R):
        b=t[j+1]-.06 if j+1<len(R) else len(x)/2/sr;o=wave.open(f'../ov/{n}/{j}.wav','wb');o.setnchannels(1);o.setsampwidth(2);o.setframerate(sr);o.writeframes(x[int(max(0,t[j]-.06)*sr)*2:int(b*sr)*2]);o.close()
    os.remove(f'voice/{n}.p.wav')
os.chdir('../ov');ps=[subprocess.Popen(['../wh/bin/python','words.py']+[f'{n}/{j}.wav' for j in range(len(R))],stdout=open(f'{n}/heard','w')) for n in N];[p.wait() for p in ps]
for n in N: print(''.join(l for l in open(f'{n}/heard') if ' 5 ' in l))
