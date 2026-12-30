const {chromium}=require('playwright'),fs=require('fs'),{spawn}=require('child_process');const [,,id,a,b,out]=process.argv
;(async()=>{const br=await chromium.launch({args:['--allow-file-access-from-files']});const p=await br.newPage({viewport:{width:1080,height:1920}});p.on('pageerror',e=>{console.log('ERR',e.message);process.exit(1)})
await p.goto('file://'+__dirname+'/'+(process.env.PAGE||'page.html')+'#'+id);await p.evaluate(()=>ready);await p.evaluate(l=>{window.loud=l},JSON.parse(fs.readFileSync(id+'.loud.json')))
const f=spawn('ffmpeg',['-y','-v','error','-f','image2pipe','-framerate','30','-c:v','mjpeg','-i','-','-c:v','libx264','-preset','veryfast','-crf','16','-threads','1','-vf','scale=out_color_matrix=bt709:out_range=tv','-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709',out],{stdio:['pipe','inherit','inherit']})
const c=await p.context().newCDPSession(p)
for(let i=+a;i<+b;i++){await p.evaluate(t=>new Promise(r=>{draw(t);requestAnimationFrame(()=>r())}),i/30);const s=await c.send('Page.captureScreenshot',{format:'jpeg',quality:94});if(!f.stdin.write(Buffer.from(s.data,'base64')))await new Promise(r=>f.stdin.once('drain',r))}
f.stdin.end();await new Promise(r=>f.on('close',r));await br.close()})()
