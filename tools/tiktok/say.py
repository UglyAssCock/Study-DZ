import json,sys,urllib.request,urllib.error,base64,wave,time
name,voice,model=sys.argv[1:4]
STYLE="""Read the text below aloud in Algerian Arabic dialect (Daridja of Algiers), NOT in formal Modern Standard Arabic. Speaker: a friendly young Algerian teacher making a TikTok video, lively, warm, clear, natural fast-ish pace. Pause briefly at each line break. Latin letters such as U n and V n are mathematics: say them with their French letter names. Read only the text.

"""
import os
if os.environ.get("CLEAR"): STYLE="""Read the text below aloud in Algerian Arabic dialect (Daridja of Algiers), not in Modern Standard Arabic. Speaker: a warm, patient young Algerian teacher explaining to a 14-year-old pupil. Calm, medium pace, very clear articulation: pronounce every letter, every number and every word ending completely. Make a clear pause after each line. Read every line exactly once, in order. Do not add, repeat or skip any word.

"""
if os.environ.get("PLAIN"): STYLE=""  # the lite model sometimes reads the instruction aloud
body={"contents":[{"parts":[{"text":STYLE+open(name+'.txt',encoding='utf8').read()}]}],"generationConfig":{"responseModalities":["AUDIO"],"speechConfig":{"voiceConfig":{"prebuiltVoiceConfig":{"voiceName":voice}}}}}
r=urllib.request.Request(f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",json.dumps(body).encode(),{"Content-Type":"application/json","x-goog-api-key":"placeholder"})
for k in range(3):
    try: d=json.load(urllib.request.urlopen(r,timeout=110)); break
    except urllib.error.HTTPError as e:
        t=e.read().decode()[:1500]; print(name,e.code,t)
        if e.code in(500,503): time.sleep(5); continue
        sys.exit(1)
p=d['candidates'][0]['content']['parts'][0]['inlineData']; raw=base64.b64decode(p['data']); print(name,p['mimeType'],len(raw),d.get('usageMetadata'))
if raw[:4]==b'RIFF': open(f'voice/{name}.wav','wb').write(raw)
else:
    with wave.open(f'voice/{name}.wav','wb') as w: w.setnchannels(1);w.setsampwidth(2);w.setframerate(24000);w.writeframes(raw)
