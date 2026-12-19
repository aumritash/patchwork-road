// Biscuit at the entrance to Frostwood. Uneven glottal pulses and two resonances.
import fs from 'node:fs'
const rate=24000,n=rate*1.45, wav=Buffer.alloc(44+n*2)
wav.write('RIFF'); wav.writeUInt32LE(wav.length-8,4); wav.write('WAVEfmt ',8)
wav.writeUInt32LE(16,16);wav.writeUInt16LE(1,20);wav.writeUInt16LE(1,22)
wav.writeUInt32LE(rate,24);wav.writeUInt32LE(rate*2,28)
wav.writeUInt16LE(2,32);wav.writeUInt16LE(16,34);wav.write('data',36);wav.writeUInt32LE(n*2,40)
let seed=378,phase=0,jitter=0,air=0
const noise=()=>((seed=Math.imul(seed,1664525)+1013904223|0)/2147483648)
const sin=Math.sin, tau=Math.PI*2
for(let i=0;i<n;i++){
 const t=i/rate
 jitter=.986*jitter+.014*noise()
 air=.83*air+.17*noise()
 phase+=(59+11*sin(3.5*t)+4*sin(23*t)+jitter*68)/rate
 const cycle=phase%1
 const rumble=.33*sin(tau*phase)+.2*sin(tau*phase*2)+Math.exp(-cycle*4)*(.84*sin(tau*5*cycle)+.45*sin(tau*13*cycle)+air)
 const env=Math.min(1,t*6,(1.45-t)*3)*(.78+.1*sin(t*39)+.12*sin(t*10))
 wav.writeInt16LE(24600*env*Math.tanh(rumble*1.6+air*.12),44+i*2)
}
fs.writeFileSync('assets/foley/growl.wav',wav)
