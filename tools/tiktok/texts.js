// texts.js ID: writes ID_a.txt … for the voice, the sentences for align.py and first guesses of the times
const fs=require('fs'),id=process.argv[2];const r=f=>fs.readFileSync(f,'utf8');const F=new Function('module',r('lessons.js')+r('full.js')+(id=='full'?'':r(`papers_js/${id}.js`))+';return FULL')({})
const j=JSON.parse(r('segs.json')),o={};let t=0,a=[];for(const b of F.boards)for(const s of b.segs){(o[b.r]??=[]).push(s[0]);a.push(+t.toFixed(2));t+=s[0].length/12+.3}
for(const k in o){fs.writeFileSync(`${id}_${k}.txt`,o[k].join('\n')+'\n');j[id+'_'+k]=o[k];console.log(k,o[k].length,o[k].join(' ').length)}
fs.writeFileSync('segs.json',JSON.stringify(j));if(id!='full'&&!fs.existsSync(`papers_js/${id}.times.js`))fs.writeFileSync(`papers_js/${id}.times.js`,'var FT='+JSON.stringify({t:a,len:+(t+2).toFixed(1)}));console.log('about',Math.round(t),'s')
