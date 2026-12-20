// Run node tools/pitch.mjs first, then node tools/eleven.mjs [dot_01|Dot|all].
// Fill in the printed JSON file with voice IDs. Use a restricted ELEVENLABS_API_KEY
// with a hard credit limit, subscription read and speech generation permissions.
// Only --generate plus an interactive confirmation will submit dialogue.
import fs from 'node:fs'
import {createInterface} from 'node:readline/promises'
const [target='dot_01',flag]=process.argv.slice(2)
const map='out/casting.json',dest='out/KettleRun-Pitch/Pitch voices/'
const lines=fs.readFileSync('out/Cast/Recording.tsv','utf8').trim().split(/\r?\n/).slice(1).map(x=>{
 const [role,id,,,text]=x.split('\t')
 if(!/^[a-z]+_[a-z0-9]+$/.test(id)||!text)throw Error('Invalid script')
 return {role:role==='Echo'?'June':role,id,text}
})
if(!fs.existsSync(map))fs.writeFileSync(map,JSON.stringify(Object.fromEntries(lines.map(x=>[x.role,''])),null,2))
const voices=JSON.parse(fs.readFileSync(map,'utf8'))
const chosen=lines.filter(x=>['all',x.role,x.id].includes(target))
if(!chosen.length)throw Error('Unknown role or take')
const pending=chosen.filter(x=>!['wav','mp3'].some(ext=>fs.existsSync(dest+x.id+'.'+ext)))
const total=pending.reduce((s,x)=>s+x.text.length,0)
console.log(map, pending.length,'new takes,',total,'characters')
if(flag!=='--generate'||!pending.length)process.exit(0)
for(const {role} of pending)if(!/^[a-zA-Z0-9_-]{8,64}$/.test(voices[role]||''))throw Error('Set voice ID for '+role)
const key=process.env.ELEVENLABS_API_KEY
if(!key)throw Error('Missing local ELEVENLABS_API_KEY')
async function request(path,data){
 const r=await fetch('https://api.elevenlabs.io/v1/'+path,{redirect:'error',signal:AbortSignal.timeout(90000),
 headers:{'xi-api-key':key,'Content-Type':'application/json'},method:data?'POST':'GET',body:data&&JSON.stringify(data)})
 if(!r.ok)throw Error('ElevenLabs HTTP '+r.status+' / stopped without retry')
 return r
}
const plan=await (await request('user/subscription')).json()
if(!['starter','creator','pro','scale','business','enterprise'].includes(plan.tier)||plan.status!=='active')throw Error('Requires an active commercial plan')
const available=plan.character_limit-plan.character_count
if(!(available>=total))throw Error('Insufficient included quota')
const input=createInterface({input:process.stdin,output:process.stdout})
const confirm=await input.question('Send '+target+' dialogue to ElevenLabs on '+plan.tier+'? '+available+' credits remain. Costs vary by voice. Confirm voice rights and key spending cap, then type GENERATE to spend credits. ')
input.close()
if(confirm!=='GENERATE')process.exit(0)
fs.mkdirSync(dest,{recursive:true})
for(const {id,role,text} of pending){
 const r=await request('text-to-speech/'+voices[role]+'?output_format=mp3_44100_128',{text,model_id:'eleven_multilingual_v2'})
 if(!r.headers.get('content-type')?.startsWith('audio/'))throw Error(id+' invalid response')
 const audio=Buffer.from(await r.arrayBuffer())
 if(audio.length<1600)throw Error('Short response '+id)
 fs.writeFileSync(dest+id+'.mp3',audio,{flag:'wx'})
 console.log(id)
}
