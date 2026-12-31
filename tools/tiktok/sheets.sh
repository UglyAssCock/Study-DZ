# sheets.sh ID…: the boards of every paper in one picture look/ID.boards.png (4 at a time)
node guess.js "$@"
cat > shot2.js <<'J'
const {chromium}=require('playwright');(async()=>{const b=await chromium.launch({args:['--allow-file-access-from-files']});await Promise.all(process.argv.slice(2).map(async id=>{const p=await b.newPage({viewport:{width:1080,height:1920}});p.on('pageerror',e=>console.log(id,'ERR',e.message));await p.goto('file://'+__dirname+'/full.html#'+id);await p.evaluate(()=>ready);console.log(id,await p.evaluate(()=>info.join(' | ')));const X=await p.evaluate(()=>B.filter(b=>b.x).map(b=>b.e-.4));let k=0;for(const x of X){await p.evaluate(x=>draw(x),x);await p.waitForTimeout(60);await p.screenshot({path:`look/${id}.${String(k++).padStart(2,'0')}.png`,clip:{x:90,y:255,width:900,height:1340}})}await p.close()}));await b.close()})()
J
node shot2.js "$@"; python3 - "$@" <<'P'
import sys,glob,os
from PIL import Image
for d in sys.argv[1:]:
    L=sorted(glob.glob(f'look/{d}.[0-9][0-9].png'));n=len(L);c=Image.new('RGB',(5*400,(n+4)//5*600),'white')
    for i,f in enumerate(L):c.paste(Image.open(f).convert('RGB').resize((392,584)),(i%5*400,i//5*600));os.remove(f)
    c.save(f'look/{d}.boards.png')
P
