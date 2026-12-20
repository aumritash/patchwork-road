// Offline scratch cast. Use Node 26, kokoro-js 1.2.1 and a local Kokoro v1 q8 directory.
// node tools/voices.mjs path/to/kokoro [output directory]
import fs from 'node:fs'
import {StyleTextToSpeech2Model,AutoTokenizer} from '@huggingface/transformers'
import {KokoroTTS} from 'kokoro-js'
const out = process.argv[3] || 'assets/voices'
fs.mkdirSync(out,{recursive:true})
const cast={ROOK:'am_onyx',WEATHER:'bf_emma',CALLER:'af_heart',BULL:'am_fenrir',SNARE:'af_river',KITE:'am_puck',JUNE:'af_heart', DOT:'af_kore', WALLY:'am_michael', WREN:'af_bella', TRANSMISSION:'am_echo'}
const only = new Set(process.argv.slice(4))
const lines = new Map()
const add = (who,text)=>lines.set(text,who)
for(const file of ['director','demo','last_stop','crew_life','galley']){
 const src=fs.readFileSync('game/demo/'+file+'.gd','utf8')
 for(const [,text] of src.matchAll(/hud[.]live[(]"([^"]+)"/g))add('JUNE',text)
 for(const [,who,text] of src.matchAll(/hud[.](?:say|reaction)[(]"([A-Z]+)", "([^"]+)"/g))add(who,text)
 for(const [,who,text] of src.matchAll(/hud[.]caption[(]"(DOT|WREN)",\s*"([^"]+)"/g))add(who,text)
 if(file==='crew_life'){
  for(const [,text] of src.split('const CHAT := [')[1].split('func _target')[0].matchAll(/"([^"]+)"/g))add('DOT',text)
  const meal=src.match(/else "DOT","([^"]+)"/)[1]
  add('DOT',meal)
  add('WREN','WREN|'+meal)
 }
 for(const [,text] of src.matchAll(/hud[.]warn[(]"([^"]+)"/g))add('DOT',text)
 for(const [,block] of src.matchAll(/const SB[123] := \[([^\]]+)\]/g))
  for(const [,text] of block.matchAll(/"([^"]+)"/g))add('JUNE',text)
 for(const line of src.split('\n').filter(x=>x.trim().startsWith('_bark(')))
  for(const [,text] of line.matchAll(/"([^"]+)"/g))add('DOT',text)
}
const calls=fs.readFileSync('game/demo/pickers.gd','utf8')
for(const [,who,a,b] of calls.matchAll(/\["(BULL|SNARE|KITE)","([^"]+)","([^"]+)"\]/g)){
 add(who,a)
 add(who,b)
}
const model=process.argv[2]==="--manifest" ? null : new KokoroTTS(
 await StyleTextToSpeech2Model.from_pretrained(process.argv[2],{dtype:'q8',device:'cpu',session_options:{intraOpNumThreads:2,interOpNumThreads:1}}),
 await AutoTokenizer.from_pretrained(process.argv[2]))
// Keep hand-directed takes and their IDs when rebuilding the scratch cast.
const prior=fs.readFileSync('assets/voices/cast.gd','utf8')
const known=JSON.parse(prior.slice(prior.indexOf('{')))
const entries=Object.entries(known)
for(const [text,id] of entries){
 if(/^(rook|caller|weather)_/.test(id)||/^dot_(9[3-9]|1[01][0-9])$/.test(id))add(id.split('_')[0].toUpperCase(),text)
}
for(const [text,who] of lines){
 const falseEcho=text.startsWith("Kid? It's cold")
 const id=known[text]??who.toLowerCase()+'_'+String(entries.length+1).padStart(2,'0')
 if(!known[text])entries.push([text,id])
 if(!model || (only.size && !only.has(id)))continue
 if(known[text] && Number(id.split('_')[1])<=111 && (who==='JUNE'||who==='TRANSMISSION')){
  // Run radio.mjs for the directed takes.
  continue
 }
 const voice=falseEcho?cast.JUNE:cast[who]
 const urgent=/Pickers|ramming|Lights!|Get them|Both sides|Hold on|Floor it|More of|Nice shot|Got one|Scrap!/.test(text)
 const soft=/Rosa|I'm gone|Neither am I|knew I'd|year[.]|cold out|Fortieth|wife|Stay|Thanks|What's|turn around/.test(text)
 const speed=urgent?1.14:soft?.88:({JUNE:.95,DOT:1.035,WREN:1.07,WALLY:.94,TRANSMISSION:.92})[who]
 const spoken=text.replace(/^WREN[|]/,'').replace("Who's Wren?","Who is Ren?").replace("Don't turn around.","Don't ... turn around.").replace("I'm gone, and","I'm gone. And").replace('Rosa.', '... Rosa.').replace('Sporefall','Spore Fall').replace('Pruitt','Prewitt').replace('...Okay,','Okay...').replace('...She','She').replace('kettle. You', 'kettle... You')

 // Give hesitations real room and let the last consonant decay.
 const reflective=/four months ago|Sorry. I lied|Okay, I met her|my name|three years ago|met June|radio room|a drawing/.test(text)||id==="dot_92"||/Forty years|My wife|kept the van|I'm gone|Neither am I|You mean it|past the woods|wasn't turning|don't open|First town|on this road/.test(text)
 const alarm=/coming after|Brace yourself|Pickers!|Floor it|ramming|Hold on/.test(text)
 const pace=({ROOK:.91,WEATHER:.94,CALLER:.85,BULL:.96,SNARE:1.06,KITE:1.14})[who]??({dot_127:.91,dot_131:.98,dot_95:.92,dot_92:.79,dot_12:.97,dot_45:1.10,dot_64:1.08,dot_76:.87,dot_77:1.13,dot_78:.91,dot_79:.88,dot_80:1.12,wren_81:.9,dot_82:1.09,dot_83:.92})[id]??(reflective?.84:alarm?1.12:who==='WREN'?.96:speed)
 const phrases=['dot_12','rook_101','dot_115','june_112','dot_127'].includes(id)?spoken.split(/(?<=[.]) +/):spoken.split(/\s*\.{3}\s*/).filter(Boolean)
 const clips=[]
 for(const part of phrases)clips.push(await model.generate(part,{voice,speed:pace}))
 const clip=clips[0]
 const pause=reflective?7600:4100
 const joined=new Float32Array(clips.reduce((n,c)=>n+c.audio.length,0)+(clips.length-1)*pause)
 let offset=0
 for(const c of clips){joined.set(c.audio,offset);offset+=c.audio.length+pause}
 clip.audio=joined
 const a=clip.audio
 let start=0,end=a.length,peak=.001,rms=0
 while(start<end && Math.abs(a[start])<.004)start++
 while(end>start && Math.abs(a[end-1])<.004)end--
 start=Math.max(0,start-1200);end=Math.min(a.length,end+7200)
 for(let i=start;i<end;i++){peak=Math.max(peak,Math.abs(a[i])); rms+=a[i]*a[i]}
 const gain=Math.min(4,(reflective?.112:alarm?.148:.135)/Math.sqrt(rms/(end-start)))
 let lp=0,base=0
 const pcm=new Float32Array(end-start+(reflective?9600:3600))
 for(let i=start;i<end;i++){
  let v=a[i]
  if(['ROOK','WEATHER','CALLER','JUNE','TRANSMISSION','KITE','BULL','SNARE'].includes(who)){
   lp+=.65*(v-lp);base+=.04*(v-base);v=(lp-base)*1.22
  }
  pcm[i-start]=.91*Math.tanh(v*gain)*Math.min(1,(i-start)/120,(end-i)/240)
 }
 if(!voice||pcm.length<5500||peak<.01||pcm.length>24*24000)throw Error(text)
 clip.audio=pcm
 await clip.save(out+'/'+id+'.wav')
 console.log(id,pcm.length/24000,text)
}
fs.writeFileSync(out+'/cast.gd','extends RefCounted\n\n# Scratch takes keyed by the displayed script. Replace individual files with approved performances.\nconst TAKES := '+JSON.stringify(Object.fromEntries(entries),null,'\t')+'\n')
