// Render original effects. Run node tools/foley.cjs from the repository root.
// Six cylinders over two crank revolutions, resonant panel modes and band-limited air.
const fs = require('node:fs')
const rate = 48000, tau = Math.PI * 2
const {sin, exp, min, max, tanh} = Math
fs.mkdirSync('assets/foley',{recursive:true})
let seed = 11235, low, mid, bass
function sound(name, seconds, fn, loop=false) {
  const n = Math.round(seconds*rate)
  const samples = new Float32Array(n)
  low = mid = bass = 0
  let peak = 0, dc = 0
  for(let i=0;i<n;i++){
    const t = i/rate, noise = 2*(seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296-1
    low += .069*(noise-low)
    mid += .39*(noise-mid)
    bass += .014*(low-bass)
    const v = fn(t,noise)
    dc += .0017*(v-dc)
    samples[i] = tanh(v-dc)*min(1,i/64,(n-1-i)/(loop?80:1800))
    peak = max(peak,Math.abs(samples[i]))
  }
  const wav = Buffer.alloc(44+n*2)
  wav.write('RIFF'); wav.writeUInt32LE(wav.length-8,4); wav.write('WAVEfmt ',8)
  wav.writeUInt32LE(16,16); wav.writeUInt16LE(1,20); wav.writeUInt16LE(1,22)
  wav.writeUInt32LE(rate,24); wav.writeUInt32LE(rate*2,28)
  wav.writeUInt16LE(2,32); wav.writeUInt16LE(16,34); wav.write('data',36)
  wav.writeUInt32LE(2*n,40)
  samples.forEach((v,i)=>wav.writeInt16LE(Math.round(v*25400/peak),44+2*i))
  fs.writeFileSync('assets/foley/'+name+'.wav',wav)
}
function engine(t) {
  const cycle = 36*t+.032*sin(tau*6*t)+.014*sin(tau*1.5*t)
  const a = cycle*tau, p = cycle%1
  const knock = exp(-10*p)*[1,.78,.9,1,.84,.93][Math.floor(cycle)%6]
  return .35*sin(a)+.36*sin(2*a+.42)+.11*sin(3*a)+.09*sin(5*a)+
    knock*(1.28*low+.42*mid+.36*sin(9*a))+.22*bass+.08*low
}
sound('diesel',4,engine,true)
sound('start',2.6,t=>engine(t*(.21+.79*min(1,t/1.4)))*min(1,t*2)*min(1,2.6-t))
sound('tyres',5,t=>bass*3+low*.29+sin(tau*81*t)*low*.38+exp(-34*(t%.25))*bass*2,true)
sound('pines',8,t=>bass*(1.1+sin(t*2))+.12*low+.025*sin(tau*381*t+3*sin(tau*.5*t))*(1+sin(tau*t/4)),true)
sound('pursuit',4,t=>.3*sin(640*t+14*sin(5*t))+.16*sin(1280*t+27*sin(5*t))+.8*low+.1*mid,true)
sound('static',1.32,t=>(mid-low)*(.45+.35*sin(28*t))+.12*sin(3790*t+120*t*t)*exp(-4*t))
sound('seam',3.7,t=>sin(Math.PI*t/3.7)*(.7*low+.12*sin(1730*t-210*t*t)+.4*sin(660*t-78*t*t)+.09*sin(2271*t-292*t*t)))
function strike(t,hz,d){
  if(t<0)return 0
  return exp(-d*t)*(.56*sin(tau*hz*t)+.28*sin(tau*hz*1.49*t)+.18*sin(tau*hz*3.11*t)+mid*exp(-32*t))
}
sound('relay',.5,t=>strike(t,1630,77)+strike(t-.114,830,45))
sound('knock',1.1,t=>strike(t,115,16)+strike(t-.37,106,12))
sound('crash',1.8,t=>3*exp(-6*t)*(mid+2*bass)+strike(t,62,4)+strike(t-.072,378,7)+strike(t-.19,236,10))
sound('bolt',1.25,t=>strike(t,125,12)+2*low*exp(-9*t)+strike(t-.048,543,8)+strike(t-.33,1123,30))
sound('hit',.72,t=>strike(t,730,12)+strike(t-.04,172,15))
sound('step',.45,t=>low*exp(-18*t)*3+strike(t,98,26))
sound('horn',1,t=>sin(2513*t)+.52*sin(3079*t)+.2*sin(5026*t))
sound('van',7.2,t=>{
  let v=0
  for(const [i,f] of [784,988,1175,0,988,784,659,0,880,784,587,0,659,0,0,0].entries()){
    if(f) v+=strike(t-i*.45,f,4.8)+.23*strike(t-i*.45,f*1.007,3)
  }
  return v
},true)

// Mechanical and radio cues. A short pressure front, then a falling barrel resonance.
sound('pressure',1.25,t=>{
  const impulse = sin(tau*(46*t+2.4*(1-exp(-15*t))))
  const air = (mid-low)*exp(-22*t)+low*exp(-5*t)
  return 1.4*impulse*exp(-5.9*t)+air*2.5+strike(t-.024,124,9)+strike(t-.10,62,6)
})
sound('air',1.18,t=>(mid-low)*min(t*45,1)*exp(-4*t)+.22*strike(t,106,17)+.1*strike(t-.31,241,17))
sound('cab',.34,t=>strike(t,342,19)+.46*strike(t-.068,512,18))
sound('tape',.55,t=>.55*mid*exp(-14*t)+strike(t-.04,632,13)+.5*strike(t-.17,478,16))
sound('bunk',.38,t=>strike(t,510,20)+strike(t-.048,684,18))
sound('counter',.48,t=>strike(t,784,13)+.56*strike(t-.112,988,16))
sound('load',4,t=>{
  const p= tau*(36*t+.027*sin(tau*6*t))
  return sin(p*1.5)*.27+sin(p*2)*.24+sin(p*3+.32)*.12+
    (.16+sin(p)*.07)*sin(p*4)+.9*bass+low*.76*exp(-6*(36*t%1))
},true)

// Pneumatic piston, cable rasp, departing shaft and spring latch.
seed=171
sound('throw',.65,(t,n)=>{
 const piston=sin(tau*(69*t+2.7*(1-exp(-61*t))))*exp(-17*t)
 const strike=(mid*2.1+n*.4)*exp(-95*t)+.36*sin(tau*912*t)*exp(-30*t)
 const hiss=(mid-low)*min(1,t*65)*exp(-10*t)*1.58
 const flight=sin(tau*(1570*t-1880*t*t))*.14*exp(-15*Math.abs(t-.106))
 return piston+strike+hiss+flight+.3*sin(tau*297*t)*exp(-14*t)
})
sound('ratchet',.23,(t,n)=>{
 const click=u=>u<0?0:(n*.62+sin(tau*1580*u)*.51+sin(tau*350*u))*exp(-57*u)
 return click(t)+.48*click(t-.031)+.7*click(t-.092)+mid*.53*exp(-13*t)
})
sound('pierce',.52,(t,n)=>{
 const ring=(sin(tau*1242*t)+.57*sin(tau*1981*t)+.7*sin(tau*735*t))*.36
 return (ring+mid*.69)*exp(-9*t)+(n+1.21*sin(tau*166*t))*exp(-34*t)
})
// First panel tears, tank ignites, chassis folds, fragments bounce out.
sound('ruin',2.25,(t,n)=>{
 const u=max(0,t-.048),v=max(0,t-.19)
 let x=(mid*2.8+.55*sin(1190*t))*exp(-21*t)
 x+=min(1,u*120)*(bass*22+low*2.4+.65*sin(tau*(42*u+2.7*(1-exp(-24*u)))))*exp(-3.36*u)
 x+=min(1,v*60)*(.56*sin(tau*94*v)+low*1.6)*exp(-10*v)
 for(const [start,freq,level] of [[.11,431,.42],[.255,810,.37],[.39,258,.3],[.482,1353,.18],[.72,673,.13],[1.04,1351,.085],[1.17,1351,.045]]){
   const a=t-start
   if(a>0)x+=level*(mid*3.1+sin(tau*freq*a)*.54+sin(tau*freq*1.47*a)*.26)*exp(-17*a)
 }
 return x
})
sound('scritch',.56,(t,n)=>low*.64*sin(6*t)**2+mid*.14*sin(12*t)**4+.06*sin(tau*(95*t+sin(15*t)*.6))*sin(6*t)**2)
