// Run from the repo root with the same dependencies as voices.mjs.
// node tools/radio.mjs ./path/to/kokoro [output directory]
// Preserve cast IDs even when story lines move between scripts.
import fs from 'node:fs'
import {StyleTextToSpeech2Model,AutoTokenizer} from '@huggingface/transformers'
import {KokoroTTS} from 'kokoro-js'
const out=process.argv[3]||'assets/voices'
fs.mkdirSync(out,{recursive:true})
const original=fs.readFileSync('assets/voices/cast.gd','utf8')
const cast=JSON.parse(original.slice(original.indexOf('{')))
const crew=fs.readFileSync('game/demo/crew_life.gd','utf8')
const model=new KokoroTTS(
 await StyleTextToSpeech2Model.from_pretrained(process.argv[2],{dtype:'q8',device:'cpu',session_options:{intraOpNumThreads:3,interOpNumThreads:1}}),
 await AutoTokenizer.from_pretrained(process.argv[2]))
// Each beat has a pace, a pause in ms and a relative vocal level.
// Keep June's identity for the imitation in the woods.
const june='af_heart'
const takes={
 june_46:[june,[.98,320,1,"Fortieth summer."],[.91,380,.86,"Hey, kid."],[.96,510,.94,"If Marge is running, I'm gone."],[1.04,0,1,"And you've got about a hundred questions."]],
 june_47:[june,[1,120,1,"Good. Hold onto them."],[.91,0,.94,"Go see the Ribs."]],
 june_48:[june,[1.09,120,1,"Biscuit gets the passenger seat."],[1.08,200,1,"Don't argue with him."],[.94,0,.82,"I never won."]],
 june_49:[june,[1.08,210,1,"Ninth summer."],[1.12,240,1,"Lou says the water came with the ship."],[.96,0,.89,"She's right."]],
 june_50:[june,[1.06,0,1,"The ship and the whale came on the same water, all of it at once."]],
 june_51:[june,[1.04,290,1,"Somebody chose how much water to send."],[.97,0,.93,"Doesn't anybody ever wonder who?"]],
 june_52:[june,[.97,180,.95,"Fortieth summer."],[1.08,0,1.03,"If you're on the Kettle, stay on the pink, and don't look at the Horn Tree, Dot!"]],
 june_53:[june,[.93,230,.95,"Kid, look after her."],[1.03,0,.87,"She'll say she doesn't need it."]],
 june_54:[june,[1.03,200,1,"And the girl who hangs round the garage?"],[.97,550,.95,"She's not from where she says."],[.87,0,.76,"Neither am I."]],
 transmission_13:[june,[.92,340,.84,"Kid? It's cold out here."],[.91,0,.88,"Can you stop a minute?"]],
 transmission_43:['am_echo',[1.09,240,1,"Old Marge? Is that you?"],[.92,0,.91,"Where's June?"]],
 fm_relay:['af_sarah',[1.04,130,1,"Relay Six to all posts."],[.96,260,.94,"No beds left."],[.97,0,.88,"Leave the porch light on for stragglers."]],
 fm_north:['am_fenrir',[1.13,180,1,"Anyone north of the pink, keep your lamps on!"],[.94,0,.9,"They move when it goes dark."]],
 fm_patrol:['am_onyx',[1.03,130,1,"Patrol Nine."],[1.08,100,1,"Find the girl in the yellow coat. Collect her radio."],[.94,0,.88,"No witnesses."]]
}
const words=s=>s.toLowerCase().replace(/[^a-z]/g,'')
for(const [id,[voice,...beats]] of Object.entries(takes)){
 const line=beats.map(b=>b[3]).join(' ')
 const key=Object.keys(cast).find(k=>cast[k]===id)??crew.split('"').find(t=>words(t)===words(line))
 if(!key||words(key)!==words(line)||id.startsWith('fm_')&&!crew.includes(key))throw Error(id+' script mismatch')
 cast[key]=id
 let clip
 const samples=[]
 for(const [speed,pause,level,text] of beats){
  clip=await model.generate(text,{voice,speed})
  const a=clip.audio
  let i=0,j=a.length
  while(i<j&&Math.abs(a[i])<.003)i++
  while(j>i&&Math.abs(a[j-1])<.003)j--
  if(j-i<3600)throw Error(text)
  i=Math.max(0,i-840);j=Math.min(a.length,j+2160)
  let sum=0
  for(let k=i;k<j;k++)sum+=a[k]**2
  const gain=level*Math.min(4,.135/Math.sqrt(sum/(j-i)))
  let base=0,lp=0
  for(let k=i;k<j;k++){
   base+=.04*(a[k]-base)
   lp+=.65*(a[k]-lp)
   samples.push(.91*Math.tanh((lp-base)*1.22*gain)*Math.min(1,(k-i)/120,(j-k)/240))
  }
  samples.push(...new Array(24*pause).fill(0))
 }
 clip.audio=Float32Array.from([...samples,...new Array(4320).fill(0)])
 await clip.save(out+'/'+id+'.wav')
 console.log(id,(clip.audio.length/24000).toFixed(2))
}
fs.writeFileSync(out+'/cast.gd',original.slice(0,original.indexOf('{'))+JSON.stringify(cast,null,'\t')+'\n')
