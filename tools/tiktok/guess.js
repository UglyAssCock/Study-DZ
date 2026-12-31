// guess.js ID…: first guesses of the times, only to look at the boards
const fs=require('fs');for(const id of process.argv.slice(2)){const S=JSON.parse(fs.readFileSync(`../ov/${id}.json`));let t=0;const a=S.map(s=>{const x=+t.toFixed(2);t+=s.length/12+.6;return x});const f=`papers_js/${id}.times.js`;if(!fs.existsSync(f))fs.writeFileSync(f,'var FT='+JSON.stringify({t:a,len:+(t+2).toFixed(1)}))}
