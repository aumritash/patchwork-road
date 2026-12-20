// Run from the project root. Produces an offline listening room and recording sheets.
import fs from 'node:fs'
const root='assets/voices/', out='out/Cast/'
fs.mkdirSync(out,{recursive:true})
const read=p=>fs.readFileSync(p,'utf8')
const script=read(root+'cast.gd')
const scenes=['director','last_stop','pickers','demo','crew_life','galley'].map(x=>read('game/demo/'+x+'.gd')).join('\n')
const directions={
 Dot:'Practical and dry. Let affection slip out sideways. Cut through the engine during a chase.',
 June:'Speak close to the mic, to one person. The tapes are familiar. Listen for the horn on the live lines.',
 Wren:'Quiet, quick and alert. She knows radios. Let her breathe when she feels safe.',
 Wally:'Older, tired, still charming. Smile when remembering Rosa. Leave room after forty years.',
 Rook:'A captain used to being obeyed. The loss leaks through when he mentions his brother.',
 Bull:'Full chest, laughing through the impact.',
 Snare:'Cool and precise. Call the shot like a mechanic guiding a lift.',
 Kite:'Fast, reckless, half out the window.',
 Caller:'Uncomfortably close. Ask as if the answer is already known.',
 Weather:'Calm, measured forecast. Give the strange detail the same weight as the snow.',
 Relay:'Exhausted dispatcher trying to sound welcoming.',
 North:'Urgent road warning. Keep the words clear.',
 Patrol:'Clipped orders. No hesitation on the final two words.',
 Echo:'Use June’s voice. Make the request gentle enough to be convincing.'
}
const rows=[],audio={}
for(const [key,id] of Object.entries(JSON.parse(script.slice(script.indexOf('{'))))){
 const line=key.replace(/^WREN[|]/,'')
 if(!scenes.includes('"'+line+'"')&&!scenes.includes('"'+id+'"'))continue
 const [name,index]=id.split('_')
 const role=({fm:index,transmission:'echo'}[name]||name).replace(/^./,x=>x.toUpperCase())
 if(!directions[role])throw Error(id)
 const b=fs.readFileSync(root+id+'.wav')
 if(b.readUInt16LE(20)!==3||b.readUInt16LE(22)!==1||b.readUInt32LE(24)!==24000||b.toString('ascii',36,40)!=='data')throw Error(id)
 const n=(b.length-44)/4, wav=Buffer.alloc(44+n*2)
 b.copy(wav,0,0,44)
 for(const [p,v] of [[4,wav.length-8],[28,48000],[40,n*2]])wav.writeUInt32LE(v,p)
 for(const [p,v] of [[20,1],[32,2],[34,16]])wav.writeUInt16LE(v,p)
 let peak=0
 for(let i=0;i<n;i++){
  const a=b.readFloatLE(44+i*4)
  peak=Math.max(peak,Math.abs(a))
  wav.writeInt16LE(Math.round(32767*Math.max(-1,Math.min(1,a))),44+i*2)
 }
 if(!(peak>.01))throw Error('silent '+id)
 audio[id]=wav.toString('base64')
 const cue=role==='June'?(scenes.includes('hud.live("'+line+'"')?'Live':'Tape'):role==='Echo'?'Imitation':+index>=120?'Optional':role
 rows.push({id,role,cue,line,seconds:+(n/24000).toFixed(2)})
}
const reel='dot_01 june_46 june_48 dot_07 wally_24 wally_29 rook_101 rook_104 snare_72 bull_70 kite_74 dot_77 dot_79 transmission_13 dot_14 wren_81'.split(' ')
if(reel.some(id=>!audio[id]))throw Error('missing excerpt')
const sample=Buffer.concat([Buffer.from(audio[reel[0]],'base64').subarray(0,44),...reel.map(id=>Buffer.from(audio[id],'base64').subarray(44))])
sample.writeUInt32LE(sample.length-8,4)
sample.writeUInt32LE(sample.length-44,40)
fs.writeFileSync(out+'KettleRun-Reel.wav',sample)
const makeSheet=rs=>['Role\tFile\tCue\tSeconds\tDialogue',...rs.map(r=>[r.role,r.id,r.cue,r.seconds,r.line].join('\t'))].join('\r\n')
fs.writeFileSync(out+'Recording.tsv',makeSheet(rows))
for(const [role,d] of Object.entries(directions)){
 const group=rows.filter(r=>r.role===role)
 if(!group.length)throw Error(role)
 fs.writeFileSync(out+role+'.txt',role+'   /   '+group.length+' takes\r\n'+d+'\r\n\r\n'+group.map(r=>r.id+'   /   '+r.cue+'\r\n'+r.line).join('\r\n\r\n'))
}
const chars=rows.reduce((s,r)=>s+r.line.length,0)
console.log(rows.length,chars,rows.reduce((s,r)=>s+r.seconds,0),reel.reduce((s,id)=>s+rows.find(r=>r.id===id).seconds,0))
fs.writeFileSync(out+'Listen.html',`<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Patchwork Road · Cast</title>
<style>
body{background:#171d20;color:#f6ead1;font:17px/1.45 system-ui;margin:5vh auto;width:min(92%,900px)}
small,a,b{color:#ffbe83}small,b{font: bold 13px monospace;letter-spacing:1px}h1{font: bold clamp(32px,6vw,66px) Georgia;margin:8px 0}
button,input,select{background:#334044;border:none;padding:12px;color:inherit;font:inherit;border-radius:5px;margin:4px 0;max-width:100%}
button,select{cursor:pointer}button:hover,#show{background:#ffbe83;color:#151c1f}
section{background:#171d20;position:sticky;top:0;padding:10px 0;border-bottom:2px solid #ffbe83}audio{width:100%;margin:9px 0;display:block}
article{border-bottom:1px solid #445056;padding:15px 0;display:flex;align-items:center;gap:10px}article div{flex:1}p{margin:5px 0}#now{color:#ffe2bf}
</style>
<small>PATCHWORK ROAD &nbsp; / &nbsp; THE KETTLE RUN</small><h1>Voices on the road</h1>
<p>${rows.length} takes · ${chars} characters · Local Kokoro recordings before in-game effects</p>
<section><button id=show>▶ Play short reel</button> <select id=role><option value="">All voices</option></select> <input id=q placeholder="Find dialogue or ID"> <button id=all>Play selection</button>
<audio id=player controls></audio><div id=now>Choose a take or start the reel.</div></section>
<p id=notes></p><main></main>
<script>
const rows=${JSON.stringify(rows)},directions=${JSON.stringify(directions)},reel=${JSON.stringify(reel)},audio=${JSON.stringify(audio)}
const el=id=>document.getElementById(id), player=el('player')
let queue=[],filtered=[]
function next(){
 if(!queue.length)return
 const r=queue.shift()
 el('now').textContent=r.role+' / '+r.id+' · '+r.line
 player.src='data:audio/wav;base64,'+audio[r.id]
 player.play().catch(()=>{})
}
function play(rs){queue=rs.slice();next()}
player.onended=next
el('show').onclick=()=>play(reel.map(id=>rows.find(r=>r.id===id)))
el('all').onclick=()=>play(filtered)
for(const name of Object.keys(directions))el('role').add(new Option(name,name))
function render(){
 const role=el('role').value,main=document.querySelector('main')
 filtered=rows.filter(r=>(!role||role===r.role)&&(r.id+' '+r.line+' '+r.cue).toLowerCase().includes(el('q').value.toLowerCase()))
 el('notes').textContent=filtered.length+' takes · '+(directions[role]||'Includes alternate choices and optional interactions. The reel avoids the ending.')
 main.replaceChildren()
 for(const r of filtered){
 const a=document.createElement('article')
 a.innerHTML='<button>▶</button><div><b></b><p></p></div><button>Copy</button>'
 a.querySelector('b').textContent=r.role+' / '+r.id+' · '+r.seconds+'s'+(r.role===r.cue?'':' · '+r.cue)
 a.querySelector('p').textContent=r.line
 a.firstChild.onclick=()=>play([r])
 a.lastChild.onclick=async()=>{try{await navigator.clipboard.writeText(r.line);a.lastChild.textContent='Copied'}catch{window.prompt('Copy dialogue',r.line)}}
 main.append(a)
 }
}
el('role').onchange=el('q').oninput=render
render()</script>`)
