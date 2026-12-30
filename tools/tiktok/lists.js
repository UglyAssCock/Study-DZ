// lists.js ID: arguments for sound.py (length, pops, board starts, wins) from the paper and its times
const fs=require('fs'),vm=require('vm'),id=process.argv[2],c={console,window:{},module:{exports:{}},require};c.window=c;vm.createContext(c)
for(const f of ['lessons.js','full.js',`papers_js/${id}.js`,`papers_js/${id}.times.js`])vm.runInContext(fs.readFileSync(f,'utf8'),c)
const {FULL,FT}=vm.runInContext('({FULL,FT})',c);let n=0,p=[],m=[],w=[]
for(const b of FULL.boards){if(n)m.push(+(FT.t[n]-.15).toFixed(2));for(const s of b.segs){const t=FT.t[n++];(s[3]||/ban/.test(String(s[2]||''))&&/class="?ban/.test(s[2])?w:s[2]?p:[]).push(t)}}
if(n!==FT.t.length)throw 'times '+FT.t.length+' sentences '+n
console.log(FT.len,p.join()||'0',m.join(),w.join())
