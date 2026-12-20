// Run node tools/art/build.mjs from the project root. Metres, Y up, forward -Z.
import * as T from 'three'
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js'
import {mergeGeometries,mergeVertices} from 'three/addons/utils/BufferGeometryUtils.js'
import {GLTFExporter} from 'three/addons/exporters/GLTFExporter.js'
import {writeFileSync} from 'node:fs'
globalThis.FileReader=class {
  async readAsArrayBuffer(blob){this.result=await blob.arrayBuffer(); this.onloadend()}
}
const {PI:P,sin:S,cos:C}=Math, H=P/2, V=(...a)=>new T.Vector3(...a)
const black=0x211f21,steel=0x554f49,edge=0xa69c82,rust=0x964421,brass=0xcd873b,bone=0xffe0a1,red=0x802f23,oil=0x293737
const sides=[-1,1], repeat=(n,fn)=>{for(let i=0;i<n;i++)fn(i,i*2*P/n)}
let parts=[],frame=new T.Matrix4()
function group(pos,rot,fn){
 const old=frame
 frame=old.clone().multiply(new T.Matrix4().makeRotationFromEuler(new T.Euler(...rot)).setPosition(...pos))
 fn();frame=old
}
function add(g,c,p=[0,0,0],r=[0,0,0]){
 if(g.index)g=g.toNonIndexed()
 g.deleteAttribute('uv')
 g.rotateZ(r[2]).rotateY(r[1]).rotateX(r[0]).translate(...p).applyMatrix4(frame)
 const color=new T.Color(c).multiplyScalar(1.36), a=new Float32Array(g.attributes.position.count*3)
 for(let i=0;i<a.length;i+=3)color.toArray(a,i)
 g.setAttribute('color',new T.BufferAttribute(a,3))
 parts.push(g)
}
async function save(name){
 const geo=mergeVertices(mergeGeometries(parts),.00001)
 const m=new T.Mesh(geo,new T.MeshStandardMaterial({vertexColors:true,roughness:.78}))
 m.name=name
 const glb=await new GLTFExporter().parseAsync(m,{binary:true})
 writeFileSync('assets/models/'+name+'.glb',Buffer.from(glb))
 console.log(name,geo.index.count/3)
 parts=[]
}
function plate(c,p,d,b=0,r){
 add(b?new RoundedBoxGeometry(...d,1,b):new T.BoxGeometry(...d),c,p,r)
}
function oval(c,p,d,r){add(new T.SphereGeometry(1,20,12).scale(...d),c,p,r)}
function rod(c,a,b,r,t=r,n=12){
 const v=V(...b).sub(V(...a))
 add(new T.CylinderGeometry(t,r,v.length(),n).applyQuaternion(new T.Quaternion().setFromUnitVectors(V(0,1,0),v.clone().normalize())),c,V(...a).addScaledVector(v,.5).toArray())
}
function pipe(c,pts,r,n=8){add(new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(p=>V(...p))),pts.length*4,r,n),c)}
function rim(c,p,R,r,rot){add(new T.TorusGeometry(R,r,8,40),c,p,rot)}
function disc(c,x,y,z,r,d,n=32){rod(c,[x,y,z],[x,y,z+d],r,r,n)}
// Split-rim dunes tyre. Profile measured along axle, revolved about local Y.
add(new T.LatheGeometry([[.27,-.222],[.38,-.243],[.49,-.23],[.58,-.186],[.598,-.14],[.598,.14],[.58,.186],[.49,.23],[.38,.243],[.27,.222]].map(a=>new T.Vector2(...a)),36),black,[0,0,0],[0,0,H])
repeat(36,(i,a)=>group([0,0,0],[a,0,0],()=>{
 for(const s of sides)plate(0x302e2b,[.11*s,.6,0],[.215,.053,.084],0,[0,s*.36,0])
}))
for(const s of sides)group([0,0,0],[0,s*H,0],()=>{
 disc(steel,0,0,0,.32,.214)
 rim(edge,[0,0,.223],.282,.018)
 rim(steel,[0,0,.24],.435,.006)
 disc(rust,0,0,.215,.188,.038)
 disc(black,0,0,.25,.094,.044,10)
 repeat(10,(i,a)=>{
  disc(edge,.138*C(a),.138*S(a),.25,.019,.025,6)
  disc(black,.229*C(a),.229*S(a),.214,.028,.004,10)
 })
})
await save('split_rim')
// Leather-bound wheel, recessed bezels, dash switches and aged rubber seals.
group([-.55,2.42,-3.78],[-.64,0,0],()=>{
 rim(0x392a23,[0,0,0],.23,.023)
 for(const a of [0,P,-H])group([0,0,0],[0,0,a],()=>{
  plate(steel,[.12,0,0],[.19,.046,.021],.009)
  for(let j=0;j<3;j++)disc(black,.095+j*.034,0,.01,.011,.003,12)
 })
 disc(black,0,0,-.025,.075,.059)
 rim(brass,[0,0,.035],.057,.005)
 disc(rust,0,0,.034,.048,.012,6)
 repeat(64,(i,a)=>{if(i%16<5)rim(i%16===0?brass:0x806343,[.23*C(a),.23*S(a),0],.023,.003,[H,0,a])})
})
await save('steering')
group([-.55,2.37,-4.02],[-.45,0,0],()=>{
 plate(oil,[0,0,0],[.65,.24,.143],.04)
 for(let i=-1;i<=1;i++)group([i*.195,0,.071],[0,0,0],()=>{
  rim(edge,[0,0,.004],.085,.007)
  disc(black,0,0,0,.081,.004)
  repeat(21,j=>{
   const a=P*1.25-j*P*1.5/20
   plate(j>16?rust:bone,[.065*C(a),.065*S(a),.005],[j%5?.011:.022,.004,.003],0,[0,0,a])
  })
  disc(brass,0,0,.009,.01,.004)
 })
})
for(const s of sides){
 group([s*.56,2.25,-4.6],[.17,0,0],()=>{
  for(const q of sides){
   plate(black,[.505*q,.54,.056],[.042,.935,.04],.009)
   plate(black,[0,.54+.447*q,.056],[1.03,.04,.04],.009)
   repeat(6,i=>disc(edge,.55*q,.115+i*.17,.05,.009,.012,6))
  }
  rod(steel,[-.4,.1,.073],[.09,.163,.073],.012)
  plate(black,[.1,.164,.073],[.65,.017,.018],0,[0,0,.06])
 })
 plate(oil,[s*1.14,2.75,-4.39],[.08,1.07,.09],.02,[.17,0,0])
 pipe(edge,[[s*1.13,2.51,-4.4],[s*1.08,2.56,-4.3],[s*1.08,2.87,-4.24],[s*1.13,2.91,-4.33]],.017)
}
plate(oil,[0,3.36,-4.26],[2.36,.148,.18],.035)
repeat(18,i=>plate(black,[-.92+i*.108,3.36,-4.166],[.066,.075,.016],.006))
// Deep-set fascia, speaker slots and dash-mounted compass.
for(const s of sides){
 plate(oil,[s*.795,2.346,-4.03],[.558,.14,.102],.021)
 repeat(10,i=>plate(black,[s*(.61+.041*i),2.348,-3.974],[.024,.082,.018],.006))
}
plate(steel,[.098,2.334,-4.03],[.46,.144,.139],.027)
plate(black,[.078,2.342,-3.953],[.254,.081,.018],.009)
repeat(14,i=>plate(i===6?rust:bone,[-.025+i*.016,2.34,-3.941],[.005,i%3?.019:.042,.007]))
for(const x of [-.085,.247]){
 disc(black,x,2.345,-3.956,.038,.039)
 rim(edge,[x,2.345,-3.912],.03,.004)
}
for(const x of [-1.09,-.99]){
 disc(steel,x,2.347,-3.97,.034,.041)
 rod(brass,[x,2.347,-3.927],[x,2.385,-3.889],.009)
}
await save('cockpit')
// Salvage armour, cage, filters and exhaust stacks.
plate(black,[0,1.72,-4.64],[1.43,.74,.09],.035)
repeat(14,i=>plate(steel,[0,1.4+i*.05,-4.7],[1.36,.024,.05],0,[.22,0,0]))
for(const s of sides){
 rim(steel,[s*.92,1.75,-4.703],.201,.032)
 repeat(5,i=>rod(black,[s*.92-.145,1.62+i*.065,-4.74],[s*.92+.145,1.62+i*.065,-4.74],.01))
 plate(oil,[s*.57,1.42,-4.84],[.135,1.26,.195],.026,[-.19,0,0])
 for(let i=0;i<4;i++)disc(edge,s*.57,1.16+i*.235,-4.895-i*.046,.033,-.045,6)
 pipe(steel,[[s*1.14,1.1,-4.5],[s*1.33,1.8,-4.63],[s*1.31,2.07,-4.78],[s*.58,2.12,-4.96],[0,2.12,-4.96]],.049)
 pipe(black,[[s*1.05,.81,-2],[s*1.38,1.1,-2.11],[s*1.4,3.98,-2.11],[s*1.42,4.45,-1.91]],.099,16)
 rod(steel,[s*1.4,1.53,-2.11],[s*1.4,3.54,-2.11],.142)
 repeat(14,i=>rod(i%6?black:edge,[s*1.4,1.6+i*.142,-2.11],[s*1.4,1.63+i*.142,-2.11],.147))
 for(let i=0;i<7;i++){
  const z=-1.42+i*.925
  if(s<0&&i===1)continue
  plate(i%3?oil:steel,[1.32*s,1.72,z],[.099,.675,.886],.029)
  for(const q of sides)for(const t of sides)
   rod(edge,[1.37*s,1.72+q*.26,z+t*.35],[1.39*s,1.72+q*.26,z+t*.35],.026,.026,6)
  repeat(4,k=>plate(black,[1.373*s,1.615+k*.067,z],[.02,.036,.42]))
 }
 plate(steel,[1.23*s,1.78,-3.49],[.09,.77,1.6],.04)
 repeat(9,k=>plate(k%3?oil:rust,[1.287*s,1.78,-4.135+k*.16],[.028,.65,.087],0,[.26,0,0]))
 for(const z of [-1.45,1.18,3.87]){
  plate(steel,[s*1.31,3.76,z],[.145,.24,1.35],.04)
  for(const q of sides)plate(black,[s*1.33,3.76,z+q*.48],[.146,.255,.075],.012)
 }
}
// Canvas baggage with broad cinch straps. Keep the playable deck open.
for(const s of sides){
 for(let j=0;j<3;j++){
  const z=-1.12+j*2.24
  const y=3.882+.018*j
  plate([0x766347,0x686146,0x75604c][j],[s*1.338,y,z],[.324,.363,1.7],.12)
  for(const q of sides){
   plate(0x473830,[s*1.342,y,z+.535*q],[.332,.382,.096],.034)
   plate(edge,[s*1.517,y,z+.535*q],[.023,.123,.114],.01)
   plate(steel,[s*1.532,y,z+.535*q],[.018,.07,.062])
  }
 }
 for(const z of [-1.64,2.3,4.416]){
  plate(steel,[s*1.31,2.947,z],[.064,1.541,.103],.014)
  repeat(9,i=>rod(edge,[s*1.346,2.32+i*.153,z],[s*1.363,2.32+i*.153,z],.019,.019,6))
 }
}
await save('marge_armour')
// Spool-fed harpoon, copper pressure line and vented shroud
group([0,.72,-.2],[.08,0,0],()=>{
 disc(black,0,0,0,.126,-1.9)
 repeat(9,i=>rim(i%3?steel:brass,[0,0,-.29-i*.18],.13,.018))
 for(const s of sides){
  plate(oil,[s*.131,0,-.87],[.056,.14,1.46],.018)
  repeat(9,i=>plate(edge,[s*.14,.071,-.29-i*.14],[.04,.013,.04]))
  pipe(rust,[[s*.1,0,-1.52],[s*.22,.05,-.93],[s*.24,.025,-.14],[s*.18,-.23,.18]],.023)
  rod(steel,[s*.17,0,0],[s*.18,-.25,.16],.041)
 }
 rod(black,[-.31,-.17,-.19],[.31,-.17,-.19],.179)
 repeat(16,i=>rim(edge,[-.225+.03*i,-.17,-.19],.18,.014,[0,H,0]))
})
await save('winch')
for(const s of sides){
 pipe(black,[[s*1.11,.49,1.54],[s*1.2,1.5,.74],[s*.84,1.99,-.36],[s*.61,1.61,-1.45],[s*.68,.64,-1.85]],.074)
 repeat(6,i=>rod(i%2?steel:rust,[s*.55,1.4-i*.07,-1.24-i*.127],[s*1.1,1.23-i*.07,-1.24-i*.127],.062))
 for(let i=0;i<3;i++){
  let x=s*(.64+i*.18)
  pipe(steel,[[x,1,.92],[x,1.85,1.36],[x,2.03+i*.21,1.7]],.072)
 }
}
repeat(9,i=>rod(steel,[-.75,.6+i*.081,-1.93],[.75,.6+i*.081,-1.93],.029))
await save('picker_cage')
// Dented ice cream concession. Gridded vents, folding stainless counter, canopy and utility wheels.
for(const s of sides){
 plate(oil,[s*1.12,.62,.4],[.08,.28,4.39],.034)
 for(const z of [-2.1,1.6])group([s*1.15,.424,z],[0,s*H,0],()=>{
  disc(black,0,0,-.23,.413,.37)
  rim(steel,[0,0,.145],.315,.063)
  disc(edge,0,0,.14,.228,.024)
  disc(oil,0,0,.163,.132,.054)
  repeat(8,(i,a)=>disc(black,.18*C(a),.18*S(a),.164,.021,.01,8))
 })
 for(const z of [-1.75,2.55]){
  plate(edge,[s*1.112,1.89,z],[.06,1.8,.08],.019)
  repeat(9,i=>rod(steel,[s*1.14,1.28+i*.163,z],[s*1.16,1.28+i*.163,z],.014))
 }
 for(const y of [1.31,2.61])plate(steel,[s*1.11,y,.4],[.051,.043,4.36])
 plate(oil,[s*.89,1,-3.288],[.35,.33,.04],.047)
 disc(bone,s*.89,1,-3.314,.113,-.033)
 plate(oil,[s*.84,1.72,2.61],[.29,1.25,.09],.02)
 repeat(12,i=>plate(edge,[s*.84,1.29+i*.075,2.667],[.21,.026,.06],0,[.27,0,0]))
}
repeat(6,i=>plate(steel,[0,.751+i*.061,-3.27],[1.27,.033,.06]))
plate(edge,[1.33,1.302,.6],[.5,.057,2.41],.019)
repeat(13,i=>{
 const c=i%2?0x993b30:0xe4c897
 plate(c,[1.46,2.466,-.51+i*.185],[.94,.073,.186],.012,[0,0,-.5])
 oval(c,[1.862,2.205,-.51+i*.185],[.026,.127,.099])
})
for(const z of [-.51,1.71])rod(steel,[1.12,1.56,z],[1.86,2.21,z],.024)
for(let i=0;i<8;i++){
 const z=-.33+i*.255
 const y=1.48+(i%3)*.062
 rod(i%2?red:brass,[1.19,1.33,z],[1.19,y,z],.063)
 rod(0xb4a07c,[1.19,1.357,z],[1.19,y-.04,z],.064)
 rod(steel,[1.19,y,z],[1.19,y+.013,z],.065)
 rod(oil,[1.19,y+.013,z],[1.19,y+.031,z],.038)
 rod(i%2?red:oil,[1.25,1.393,z],[1.257,1.393,z],.023,.023,6)
}
plate(steel,[1.143,1.89,-1.11],[.055,.78,.68],.02)
repeat(8,i=>plate(black,[1.174,1.61+i*.08,-1.11],[.053,.042,.55]))
oval(0xbd6454,[0,4.31,1.3],[.624,.565,.625])
repeat(9,(i,a)=>oval(0xc16a5c,[.5*C(a),4.212,1.3+.5*S(a)],[.185,.15,.185]))
repeat(9,i=>rim(0x9b5d32,[0,3.05+i*.13,1.3],.18+i*.042,.02,[H,0,0]))
// Wally's handmade notice pinned inside the serving hatch.
group([1.15,1.93,.09],[0,H,-.054],()=>{
 plate(0xd8b980,[0,0,0],[.494,.594,.018],.007)
 plate(0x694434,[0,.028,.013],[.388,.308,.008])
 oval(0x302124,[0,.045,.028],[.111,.134,.013])
 oval(0xd69667,[0,.036,.042],[.073,.093,.011])
 oval(0x302124,[-.038,.111,.056],[.081,.032,.006],[0,0,.54])
 oval(red,[0,-.106,.042],[.145,.051,.009])
 for(const s of sides){
  oval(black,[s*.031,.048,.054],[.012,.006,.003])
  plate(0xb09261,[s*.184,.267,.023],[.143,.044,.007],0,[0,0,s*-.68])
 }
 pipe(red,[[-.024,.006,.055],[0,-.004,.055],[.024,.006,.055]],.004)
})
await save('concession')
// Sculpt a continuous face surface with a tapered jaw, recessed temples and cheek planes.
function loft(c,rows,f){
 const verts=[],idx=[],n=32
 rows.forEach(([y,w,d,z],i)=>repeat(n,(j,a)=>{
  const x=S(a)*w
  verts.push(x,y,z-C(a)*d+(C(a)>0?f(x,y)*C(a):0))
  const k=i*n+j,l=i*n+(j+1)%n
  if(i)idx.push(k-n,k,l,l,l-n,k-n)
 }))
 const g=new T.BufferGeometry()
 g.setAttribute('position',new T.Float32BufferAttribute(verts,3));g.setIndex(idx);g.computeVertexNormals();add(g,c)
}
for(const who of ['wally','wren','dot']){
 const w=who==='wally',kid=who==='wren'
 const skin=w?0xbf7954:kid?0xc98259:0x915335,hair=w?0xb4a18a:kid?0x3b2422:0x241c1d
 const accent=w?red:kid?0x326259:brass
 loft(skin,[[-.017,.001,.001,-.09],[-.011,.05,.063,-.077],[.02,w?.098:.078,.095,-.048],[.054,.108,.112,-.031],[.086,.128,.129,-.014],[.107,.132,.136,-.006],[.122,.131,.133,-.004],[.148,.133,.14,-.005],[.186,.13,.131,0],[.242,.103,.104,0],[.272,.001,.001,0]],
 (x,y)=>-.012*Math.exp(-(((Math.abs(x)-.068)/.033)**2+((y-.09)/.021)**2)))
 oval(hair,[0,.187,.029],[.146,.113,.154])
 oval(skin,[0,.108,-.145],[.019,.052,.023],[-.34,0,0])
 oval(skin,[0,.081,-.166],[w?.032:.022,.019,w?.03:.019])
 for(const s of sides){
  oval(skin,[s*.131,.099,.002],[.025,.043,.023])
  oval(0x803f32,[s*.144,.1,-.012],[.011,.024,.01])
  oval(hair,[s*.122,.157,.023],[.026,.076,.089])
  oval(0x693c34,[s*.019,.073,-.169],[.007,.004,.007])
  pipe(0x814933,[[.028*s,.104,-.139],[.055*s,.099,-.136],[.083*s,.105,-.118]],.002)
  if(w){
   oval(hair,[s*.041,.061,-.15],[.052,.016,.021],[0,s*.29,-s*.18])
   pipe(0x804630,[[s*.033,.069,-.148],[s*.056,.054,-.137],[s*.065,.03,-.12]],.0023)
   repeat(6,i=>rod(0x877561,[s*(.008+i*.012),.06,-.17+i*.004],[s*(.018+i*.012),.043,-.168+i*.004],.003,.001))
  }
  if(kid){
   rod(black,[s*.135,.112,0],[s*.184,.112,0],.078)
   rim(edge,[s*.186,.112,0],.06,.006,[0,H,0])
   rod(oil,[s*.183,.112,0],[s*.2,.112,0],.049)
   rod(brass,[s*.2,.112,0],[s*.203,.112,0],.026,.026,6)
  }
 }
 if(w){
  oval(0xc6af89,[0,.219,.009],[.159,.094,.16])
  rod(red,[0,.198,0],[0,.226,0],.16,.161,32)
  oval(red,[0,.201,-.123],[.145,.012,.115],[-.08,0,0])
  disc(brass,0,.247,-.15,.028,-.01,8)
  for(const s of sides)pipe(steel,[[0,.313,0],[s*.069,.29,-.069],[s*.104,.222,-.12]],.002)
 }else if(kid){
  pipe(black,[[-.167,.131,0],[-.133,.264,0],[0,.307,0],[.133,.264,0],[.167,.131,0]],.015)
  repeat(9,i=>oval(hair,[-.1+i*.024,.207+.024*C(i*.5),-.107+.004*(i-4)**2],[.028,.054,.034],[0,0,.48]))
 }else{
  oval(hair,[0,.19,.184],[.102,.115,.102])
  rod(0x37645c,[0,.184,0],[0,.231,0],.158)
  for(const s of sides){
   rim(brass,[.071*s,.224,-.139],.059,.011)
   disc(oil,.071*s,.224,-.133,.054,-.012)
   oval(edge,[.071*s-.014,.245,-.147],[.024,.004,.003],[0,0,.35])
  }
 }
// Repaired eyewear and small asymmetries carry through facial animation.
 if(w){
  for(const s of sides){
   rim(steel,[s*.057,.119,-.16],.046,.0038)
   pipe(steel,[[s*.102,.124,-.16],[s*.134,.128,-.086],[s*.14,.131,.012]],.0035)
   for(let i=0;i<3;i++)pipe(0x914b32,[[s*.084,.116,-.119],[s*.103,.113+i*.006,-.097],[s*.114,.111+i*.009,-.075]],.0016)
  }
  rod(brass,[-.013,.127,-.168],[.013,.127,-.168],.004)
  repeat(3,i=>rim(0xaca080,[.136,.129,-.067+i*.008],.006,.003))
 }else if(kid){
  for(const s of sides)repeat(8,i=>{
   const x=.033+.008*i
   oval(0x99462f,[s*x,.087+.006*S(i*4+s),-.015-.129*Math.sqrt(1-(x/.128)**2)-.012*Math.exp(-(((x-.068)/.033)**2))],[.0026,.002,.0027])
  })
  repeat(4,i=>plate(0xc7ad79,[-.103+i*.013,.287+i*.005,0],[.012,.04,.039],.003,[0,0,.45]))
  pipe(oil,[[.175,.08,0],[.161,.01,-.02],[.131,-.041,.016],[.077,-.048,.056]],.004)
 }else{
  rim(brass,[.14,.044,-.008],.022,.004)
  pipe(0x643123,[[-.086,.093,-.123],[-.068,.077,-.135],[-.061,.056,-.126]],.0028)
  repeat(3,i=>rod(0xbe8560,[-.087+.007*i,.092-.009*i,-.12-i*.006],[-.076+.007*i,.095-.009*i,-.127-i*.004],.0013))
 }
 await save(who+'_head')
 for(const s of sides){
  pipe(0x49372b,[[s*.133,.49,-.095],[s*.171,.399,-.139],[s*.137,.223,w?-.22:-.15],[s*.107,.02,-.18]],.023)
  plate(edge,[s*.164,.375,-.161],[.057,.044,.013],.005)
  plate(steel,[s*.164,.375,-.17],[.037,.021,.007])
  for(let i=0;i<3;i++)disc(brass,s*.108,.04+i*.032,-.202,.006,-.008,8)
 }
 const z=w?-.239:-.176
 plate(w?0x824334:oil,[0,.164,z],[.22,.138,.033],.015)
 plate(w?0x995444:0x41504b,[0,.207,z-.018],[.223,.061,.015],.006)
 for(const s of sides)disc(brass,s*.072,.19,z-.03,.009,-.007,10)
 await save(who+'_workwear')
}
// Bent wind pumps, abandoned on the verge.
for(const s of sides)for(const t of sides){
 const leg=y=>[s*(1.24-.105*y),y,t*(1.24-.105*y)]
 rod(steel,leg(0),leg(9),.093,.045,6)
 repeat(5,i=>{
  const a=leg(i*1.76),b=leg((i+1)*1.76)
  rod(rust,a,[-b[0],b[1],b[2]],.031)
  rod(steel,a,[b[0],b[1],-b[2]],.03)
  rod(steel,a,[-a[0],a[1],a[2]],.04)
 })
}
plate(steel,[0,8.9,0],[1.17,.28,1.17],.06)
rod(black,[0,8.9,0],[0,10,0],.17)
disc(rust,0,10,0,.32,1.12)
rim(steel,[0,10,1],1.69,.048)
repeat(17,(i,a)=>group([0,10,1],[0,0,a],()=>{
 if([1,2,7,13].includes(i))return
 rod(steel,[0,0,0],[0,2.42,0],.041)
 plate(i%3?edge:rust,[0,1.92,0],[.433,1.2,.044],0,[0,.49,0])
 plate(red,[0,2.33,0],[.443,.12,.054],0,[0,.49,0])
}))
rod(steel,[0,10,0],[0,10,-3.74],.075)
plate(red,[0,10,-3.35],[.08,1.42,1.6],0,[.21,0,0])
await save('windpump')
// Biscuit's missing left foreleg, goggles and neckerchief are story details.
const dog=new T.Group()
function joint(name,pivot){
 const geo=mergeVertices(mergeGeometries(parts),.00001)
 geo.translate(...pivot.map(v=>-v))
 const m=new T.Mesh(geo,new T.MeshStandardMaterial({vertexColors:true,roughness:.8}))
 m.position.set(...pivot)
 m.name=name
 dog.add(m)
 parts=[]
}
const fur=0xc47a3d,cream=0xffe6b9,toast=0x7a4028
oval(fur,[0,.392,0],[.157,.185,.309])
oval(cream,[0,.387,-.18],[.145,.193,.14])
oval(0x995032,[0,.488,.07],[.135,.097,.196])
for(const s of sides)for(let i=0;i<4;i++)
 rod(cream,[s*.102,.44-i*.022,-.213],[s*(.166-i*.012),.389-i*.025,-.234],.038,.003)
joint('Coat',[0,.33,0])
oval(fur,[0,.619,-.289],[.183,.172,.174])
oval(cream,[0,.57,-.386],[.145,.11,.094])
oval(cream,[0,.676,-.44],[.033,.081,.019])
for(const s of sides){
 oval(s>0?toast:0xa65b2e,[s*.085,.648,-.415],[.078,.077,.039],[0,-s*.23,0])
 oval(cream,[s*.073,.703,-.452],[.035,.012,.009],[0,0,s*.18])
 oval(cream,[s*.05,.567,-.442],[.064,.045,.058])
 for(let i=0;i<3;i++)oval(toast,[s*(.059+i*.012),.562+.009*(i%2),-.497+i*.002],[.003,.003,.004])
 for(let i=0;i<3;i++)rod(fur,[s*.126,.616-i*.024,-.34],[s*(.207-i*.01),.582-i*.025,-.333],.037,.001)
}
oval(0x271d21,[0,.521,-.448],[.078,.035,.041])
oval(0xec8179,[.008,.497,-.465],[.036,.039,.023])
pipe(0xb45156,[[.007,.516,-.486],[.006,.5,-.488],[.008,.486,-.486]],.002)
oval(black,[0,.602,-.496],[.051,.032,.033])
oval(0x87695a,[-.012,.619,-.521],[.018,.005,.005])
for(const s of sides)oval(0x100c12,[s*.026,.6,-.522],[.008,.006,.005])
// Worn goggles ride above his eyes, keeping both pupils visible.
pipe(0x452825,[[-.172,.7,-.277],[-.115,.726,-.17],[0,.728,-.137],[.115,.726,-.17],[.172,.7,-.277]],.014)
for(const s of sides){
 group([s*.066,.763,-.382],[-.56,-s*.22,0],()=>{
  rim(0x523329,[0,0,0],.055,.015)
  rim(brass,[0,0,-.01],.055,.008)
  disc(0x194047,0,0,0,.049,-.01)
  oval(0x93ccb7,[-.011,.016,-.011],[.026,.004,.002],[0,0,.51])
 })
}
joint('Snout',[0,.49,-.21])
for(const s of sides){
 const x=s*.076
 oval(0x26191b,[x,.648,-.448],[.043,.049,.022])
 oval(0x98532a,[x,.644,-.462],[.034,.04,.015])
 oval(0x150f13,[x-s*.003,.651,-.47],[.029,.034,.013])
 oval(0xfff5d8,[x-.01,.67,-.482],[.011,.012,.005])
 oval(cream,[x+.015,.64,-.483],[.004,.004,.002])
 joint(s>0?'EyeL':'EyeR',[x,.648,-.448])
 const folded=s<0
 group([s*.131,.706,-.262],[.12,0,-s*(folded?1.88:.35)],()=>{
  oval(toast,[0,.043,0],[.069,.119,.049])
  oval(0xcf8064,[0,.057,-.031],[.043,.087,.022])
  oval(fur,[0,.012,-.033],[.048,.041,.023])
 })
 joint(s>0?'EarL':'EarR',[s*.131,.706,-.262])
}
 for(const s of sides)oval(fur,[s*.092,.303,.159],[.089,.169,.105],[-.38,0,0])
 joint('Haunches',[0,.32,.15])
for(const [x,z] of [[.09,-.216],[-.093,.204],[.093,.204]]){
 rod(fur,[x,.364,z],[x,.056,z+.022],.058,.035)
 oval(cream,[x,.049,z],[.056,.049,.078])
 for(let toe=-1;toe<=1;toe++)oval(cream,[x+.031*toe,.032,z-.057],[.022,.026,.036])
  joint(z<0?'Front':x<0?'LeftHind':'RightHind',[x,.34,z])
}
pipe(fur,[[0,.412,.226],[.031,.47,.352],[.08,.606,.427],[.123,.647,.352]],.041)
oval(cream,[.123,.644,.349],[.046,.046,.068],[-.36,0,0])
joint('Tail',[0,.412,.226])
 rim(red,[0,.505,-.21],.153,.038,[1.12,0,0])
disc(brass,0,.412,-.336,.031,-.009,8)
joint('Scarf',[0,.48,-.21])
writeFileSync('assets/models/biscuit.glb',Buffer.from(await new GLTFExporter().parseAsync(dog,{binary:true})))
// Cabin: enamel kettle, latches, quilt rolls, pleated seat backs and windscreen wiring.
for(const s of sides){
 repeat(6,i=>plate(0x67442f,[s*.55-.21+i*.084,2.21,-3.012],[.092,.685,.186],.042,[-.11,0,0]))
 plate(0x684733,[s*.55,2.62,-2.97],[.38,.19,.186],.052)
 if(s>0)for(const z of [2.79,4.691]){
  rod(steel,[s*.413,1.42,z],[s*.413,3.94,z],.036)
  for(const y of [1.79,2.99])rod(brass,[s*.413,y,z],[s*.413,y+.052,z],.045)

 }
}
for(const y of [1.82,3.03]){
 const c=y<2?0xad6a2c:0x486355
 plate(0x626b68,[.835,y+.067,3.75],[.792,.146,1.902],.067)
 plate(cream,[.838,y+.188,4.451],[.65,.176,.403],.08)
 repeat(10,i=>plate(c,[.828,y+.142,2.936+i*.134],[.762,.144,.159],.064))
 for(const z of [2.98,3.055,4.04,4.115])plate(edge,[.827,y+.214,z],[.698,.011,.029],.005)
}
for(const z of [1.13,1.746,2.364]){
 plate(0x67442f,[-.697,1.844,z],[.072,.745,.586],.02)
 plate(0x44352a,[-.655,1.83,z],[.029,.578,.442],.014)
 rod(edge,[-.601,2.02,z-.112],[-.601,2.02,z+.112],.017)
 for(const s of sides)rod(steel,[-.661,2.02,z+s*.11],[-.6,2.02,z+s*.11],.021)
}
oval(red,[-.952,2.446,1],[.14,.12,.14])
rim(edge,[-.952,2.54,1],.085,.008,[H,0,0])
pipe(black,[[-.95,2.49,.877],[-.95,2.684,.923],[-.95,2.684,1.078],[-.95,2.49,1.123]],.017)
rod(steel,[-.864,2.425,1],[-.757,2.565,1],.052,.023)
rim(0x7d3027,[-.72,1.532,3.65],.395,.077,[H,0,0])
repeat(4,i=>pipe([black,rust,steel,oil][i],[[-1.13,3.33,-4.19],[-.71,3.301-.015*i,-4.2],[.08,3.31,-4.24],[.74,3.278-.022*i,-4.247],[1.14,3.34,-4.21]],.008))
plate(steel,[.32,2.91,-3.921],[.089,.153,.069],.024)
repeat(6,i=>plate(black,[.32,2.896+.012*i,-3.884],[.058,.005,.007]))
await save('cabin')
// Frostwood. The eyes are separate emissive geometry in Godot.
const ash=0x282b33, ivory=0xa8997b
loft(ash,[[6.8,.03,.03,0],[6.99,.38,.31,0],[7.6,.22,.24,0],[8.61,.42,.35,-.123],[9.28,.711,.45,-.159],[9.49,.26,.21,-.26],[9.86,.161,.211,-.38]],()=>0)
oval(ash,[0,9.99,-.54],[.288,.452,.347],[.32,0,0])
oval(ivory,[0,9.798,-.786],[.144,.34,.189],[.48,0,0])
for(const s of sides){
 const p=(x,y,z)=>[x*s,y,z]
 rod(ash,p(.59,9.28,-.18),p(1.09,6.73,.146),.18,.074)
 rod(ash,p(1.09,6.73,.146),p(.92,3.52,-.462),.092,.046)
 repeat(4,i=>rod(ash,p(.92,3.52,-.462),p(.65+i*.162,2.186+.23*S(i),-.731+i*.152),.051,.007))
 repeat(6,i=>pipe(0x554c46,[p(.03,9.26-i*.173,-.646+i*.025),p(.628-i*.047,9.13-i*.17,-.22),p(.1,9.235-i*.17,.264-i*.018)],.036,5))
 pipe(ash,[p(.089,10.2,-.56),p(.56,10.7,-.256),p(.933,11.17,-.42),p(1.17,12,.21)],.068)
 repeat(5,i=>rod(ash,p(.5+i*.125,10.64+i*.203,-.31),p(.5+i*.146+.491*C(i*P),11.36+i*.212,-.47),.069,.006))
}
await save('stilt')
// Joint-local legs point down, with their origins on the hip and knee.
rod(ash,[0,0,0],[0,-3.18,0],.225,.108)
oval(ash,[0,-3.18,0],[.163,.22,.15])
await save('stilt_thigh')
rod(ash,[0,0,0],[0,-4.1,0],.114,.037)
rod(ash,[0,-3.83,0],[0,-4.11,-.22],.067,.012)
await save('stilt_shin')

// Steering gloves rotate with the plane of the rim.
group([-.55,2.42,-3.78],[-.64,0,0],()=>{
 for(const s of sides){
  oval(0x573928,[s*.237,.043,.031],[.054,.067,.055])
  oval(0x805239,[s*.236,.04,.071],[.045,.051,.019])
  for(let i=0;i<4;i++){
   const y=.007+i*.024,x=s*Math.sqrt(.23*.23-y*y)
   pipe(0x70432b,[[x+s*.039,y,.045],[x+s*.031,y,-.01],[x,y,-.034],[x-s*.022,y,-.016]],.013)
   rod(0xa1774b,[x+s*.029,y,.06],[x+s*.017,y,.065],.004)
  }
  oval(0x6e412a,[s*.197,.065,.031],[.022,.048,.025],[-.32,0,-s*.33])
  plate(steel,[s*.243,.011,.085],[.043,.018,.009],.003)
 }
})
await save('gloves')

// The municipal tank has been dry for years. Local +Z faces approaching traffic.
const salt=0xaca080, patina=0x38615c, oxide=0x773622
for(const s of sides)for(const t of sides){
 rod(steel,[s*2.21,-1.8,t*2.21],[s*1.68,7.6,t*1.68],.14,.105,8)
 plate(oxide,[s*2.1,.2,t*2.1],[.46,1.5,.46])
 for(const y of [0,3.6]){
  const a=2.11-y*.056,b=a-.2
  rod(rust,[s*a,y,t*a],[-s*b,y+3.6,t*b],.055)
  rod(steel,[s*a,y,t*a],[s*b,y+3.6,-t*b],.061)
 }
}
for(const s of sides){
 plate(oil,[0,7.3,s*1.74],[5.9,.32,.21])
 plate(steel,[s*1.74,7.32,0],[.23,.32,5.9])
 rod(steel,[2.75,-.4,s*.32],[2.75,8.4,s*.32],.047)
}
repeat(22,i=>rod(rust,[2.75,.18+i*.36,-.32],[2.75,.18+i*.36,.32],.03))
rod(oxide,[0,6.42,0],[0,7.57,0],.55,2.5,32)
rod(patina,[0,7.57,0],[0,11.48,0],2.5,2.5,32)
rod(salt,[0,8.82,0],[0,10.67,0],2.51,2.51,32)
rod(oxide,[0,11.48,0],[0,12.61,0],2.84,.23,32)
for(const y of [7.53,7.82,8.8,10.68,11.46])rim(steel,[0,y,0],2.49,.064,[H,0,0])
repeat(32,(i,a)=>group([2.5*S(a),0,2.5*C(a)],[0,a,0],()=>{
 rod(steel,[0,11.49,.3],[0,12.59,-2.26],.03)
 const l=.13+.75*S(i*7)**4
 plate(i%3?oxide:rust,[0,10.67-l/2,.012],[.031,l,.025])
 for(const y of [7.99,10.84,11.26])disc(steel,0,y,0,.045,.049,6)
}))
// Overflow, flanged valve and the chained distribution hatch.
pipe(oil,[[0,6.6,0],[0,3.2,0],[0,1.1,.2],[0,1,2.4]],.21)
disc(steel,0,1,2.33,.32,.14)
rim(red,[0,1,2.6],.29,.036)
repeat(5,(i,a)=>rod(red,[0,1,2.6],[.29*C(a),1+.29*S(a),2.6],.021))
plate(patina,[0,9.71,2.49],[4.12,1.46,.16],.065)
plate(black,[0,3.32,2.12],[4.76,1.48,.18])
repeat(4,i=>plate(i%2?oxide:red,[0,2.8+i*.35,2.24],[4.7,.33,.08]))
for(const s of sides){
 plate(steel,[2.08*s,3.32,2.31],[.1,1.61,.1])
 for(const y of [2.76,3.88])disc(edge,2.08*s,y,2.36,.041,.04,6)
}
plate(bone,[0,5.38,2.05],[4.22,.18,.16])
plate(oil,[0,5.88,2.02],[3.85,.84,.13])
for(const s of sides)rod(steel,[s*1.85,4.7,1.8],[s*1.85,6.65,2.03],.046)
// Torn strips knotted to a bent aerial.
rod(black,[0,12.4,0],[.44,15.2,0],.075,.036)
for(let j=0;j<3;j++)repeat(8-j*2,i=>{
 const point=k=>[.41+.46*k,15-j*.24-.14*k+.12*S(k*1.3),.37*S(k)]
 rod(j===1?salt:red,point(i),point(i+1),.128-i*.013,.115-i*.013,4)
})
await save('water_tower')

plate(oil,[0,1.065,-4.83],[2.65,.357,.32],.06)
repeat(11,i=>plate(i%2?black:brass,[-1.1+i*.22,1.07,-4.996],[.173,.255,.02],0,[0,0,-.29]))
rod(steel,[-1.32,1.39,-4.89],[1.32,1.39,-4.89],.054)
await save('front_guard')
// Crumpled bumper. The broken end folds down around the passenger tow point.
plate(oil,[-.39,1.065,-4.83],[1.87,.357,.32],.058)
group([.53,1.065,-4.83],[0,-.24,-.39],()=>{
 plate(steel,[.41,0,0],[.83,.35,.3],.044)
 for(let i=0;i<3;i++)plate(i%2?black:rust,[.145+.215*i,0,-.158],[.171,.25,.03],0,[0,0,-.31])
})
repeat(8,i=>plate(i%2?black:brass,[-1.1+i*.22,1.07,-4.996],[.173,.255,.02],0,[0,0,-.29]))
pipe(steel,[[-1.32,1.39,-4.89],[.32,1.39,-4.89],[.65,1.33,-4.84],[1.3,1.12,-4.68]],.052)
pipe(black,[[.51,1.01,-4.79],[.71,.51,-4.89],[.87,.65,-4.76],[1.07,.94,-4.62]],.024)
for(const s of sides)repeat(5,i=>{
 const z=-4.04+i*.155
 rod(i%2?rust:edge,[1.306*s,1.52+i*.055,z],[1.306*s,1.6+i*.055,z+.35],.021,.002,5)
})
repeat(7,i=>rod(i%2?steel:rust,[.34+i*.037,.94,-5.01],[.45+i*.025,1.2,-5.015],.016,.002,4))
await save('bent_guard')
// Impact in the top corner of the driver's pane. Keep the sightline open.
function glass(x,y){return [x,2.25+y,-4.6+y*.18/1.05]}
repeat(11,(i,a)=>{
 const pt=(r,t)=>glass(-.935+r*C(t),.827+r*S(t))
 const a1=a+.17*S(i*12),length=i===7?.25:i===10?.225:.077+.027*C(i*5)
 const tint=i%3?0xa9ac9c:0x514744
 rod(tint,pt(.003,a),pt(.043,a1),.0028,.0018,5)
 rod(tint,pt(.043,a1),pt(length,a),.0019,.0006,5)
 if(i%3)rod(edge,pt(.043,a1),pt(.042,a+P*2/11),.0011,.0007,4)
})
await save('star_crack')
// A roadside court built from former ferry cabins. +Z is the porch.
const chalk=0xc4a475,blue=0x326260,tar=0x30292a
for(let i=0;i<3;i++)group([(i-1)*4.2,0,0],[0,0,0],()=>{
 plate(i===1?0xa78059:chalk,[0,.86,0],[4.19,4.62,4.25])
 plate(blue,[0,.23,2.14],[4.19,1.12,.07])
 plate(tar,[-1.22,1.44,2.16],[1.16,2.39,.13])
 if(i!==1){
  plate(i?oxide:blue,[-1.22,1.39,2.235],[.996,2.27,.047])
  disc(brass,-.88,1.41,2.26,.055,.066)
 }
 plate(steel,[.69,1.78,2.16],[2.04,1.51,.13])
 plate(black,[.69,1.78,2.24],[1.91,1.38,.04])
 repeat(3,k=>plate(0x43504d,[.06+k*.63,1.8,2.269],[.57,1.31,.02]))
 for(const s of sides){
  plate(s>0?0x68432d:0x885334,[.69,1.74+s*.18,2.32+s*.028],[2.31,.19,.052],0,[0,0,s*(.24+i*.11)])
  for(const j of sides)disc(steel,.69+j*.96,1.74+s*.18+j*s*(.24+i*.11),2.38,.026,.018,6)
 }
 // A rusted window unit, cracked door numbers and old enamel conduit.
 plate(oxide,[.87,.94,2.4],[1.09,.42,.51],.04)
 plate(edge,[.87,.94,2.667],[.96,.34,.04])
 repeat(5,k=>plate(black,[.87,.817+.059*k,2.695],[.83,.032,.04],0,[.43,0,0]))
 pipe(steel,[[1.39,1,2.45],[1.72,.88,2.24],[1.72,2.84,2.24],[1.3,2.88,2.24]],.027)
 disc(blue,-1.22,2.76,2.14,.161,.04)
 repeat(i+1,k=>plate(chalk,[-1.22-.043*i+.086*k,2.76,2.185],[.034,.15,.023]))
 for(const x of [-1.93,1.96]){
  rod(oxide,[x,.1,2.14],[x,3.02,2.14],.059)
  repeat(3,k=>plate(rust,[x+.08*k,2.99-.067*k,2.146],[.05,.5-.11*k,.015]))
 }
 if(i===1){
  for(const s of sides)plate(0x775039,[-1.22,1.5,2.277+.035*s],[1.63,.176,.048],0,[0,0,.65*s])
  group([.69,.52,2.99],[0,-.21,.11],()=>{
   plate(0x673723,[0,0,0],[1.28,.76,.39],.093)
   for(const x of [-.43,.43])plate(steel,[x,0,0],[.086,.78,.404],.025)
   pipe(tar,[[-.175,.37,0],[-.14,.49,0],[.14,.49,0],[.175,.37,0]],.029)
  })
 }
 plate(oxide,[0,3.18,.47],[4.2,.17,5.84])
 repeat(14,k=>{
  if(i===2&&k>5&&k<12)return
  plate(k%4?steel:rust,[-1.95+.3*k,3.29,.43],[.295,.075,5.88],0,[0,0,.13])
 })
 rod(oxide,[-1.93,-.4,3.17],[-1.93,3.18,3.17],.083)
 plate(blue,[0,3.04,3.37],[4.2,.32,.11])
 plate(chalk,[0,2.95,3.44],[4.2,.054,.028])
 repeat(3,k=>plate(steel,[-1.22,.21+k*.12,2.86],[1.5,.16,1.18-k*.34]))
})
rod(oxide,[6.12,-.5,3.17],[6.12,3.18,3.17],.083)
for(const x of [-5.95,5.95])rod(steel,[x,3.1,0],[x,4.12,0],.105)
pipe(tar,[[-5.95,4.12,0],[-1,3.47,.3],[5.95,4.12,0]],.023)
for(let i=0;i<3;i++)plate(0x79523a,[5.01,2.99-i*.33,2.83],[.31,.14,3.1],0,[-.53,.17*i,0])
await save('motor_court')
// Enamel marquee on a skewed steel mast with dead bulb sockets.
rod(blue,[0,-1.7,-.18],[.47,8.2,-.18],.22,.16)
for(const y of [1,1.3,2.7,2.85])rod(oxide,[.056*y,y,-.18],[.056*y,y+.1,-.18],.236)
group([.33,5.42,0],[0,0,-.085],()=>{
 plate(chalk,[0,0,0],[5.67,1.98,.37],.16)
 plate(oxide,[0,0,.2],[5.38,1.73,.14],.064)
 for(const s of sides)repeat(16,i=>disc(i%5===2?black:brass,-2.44+i*.326,.748*s,.27,.047,.052,7))
 plate(tar,[0,-1.61,0],[3.9,.87,.28],.06)
 for(const x of [-1.55,1.55])rod(steel,[x,-.9,0],[x,-1.4,0],.042)
})
disc(blue,.4,7.23,0,.94,.24)
rim(chalk,[.4,7.23,.25],.822,.049)
repeat(8,(i,a)=>rod(brass,[.4,7.23,.28],[.4+C(a)*(i%2?.4:.72),7.23+S(a)*(i%2?.4:.72),.28],.104,.012,6))
await save('motel_sign')
// Last ferry departure booth, still sealed behind a rolling steel shutter.
plate(blue,[0,1.,0],[3.91,4.4,2.38])
plate(oxide,[0,3.32,0],[4.85,.27,3.44])
plate(chalk,[0,3.46,0],[4.96,.057,3.52])
plate(black,[0,1.93,1.21],[2.91,1.63,.18])
repeat(14,i=>plate(i%4?steel:0x6e5741,[0,1.26+i*.11,1.33],[2.81,.097,.07],0,[.23,0,0]))
plate(edge,[0,1.07,1.57],[3.43,.13,.81])
plate(oxide,[0,2.98,1.28],[3.52,.52,.175])
for(const s of sides){
 rod(steel,[s*1.85,-1,1.68],[s*1.85,3.26,1.68],.073)
 plate(black,[s*1.96,1.94,.05],[.052,1.34,1.36])
 repeat(6,k=>rod(steel,[s*2.,1.23,.62-.232*k],[s*2.,2.65,.62-.232*k],.025))
}
for(let i=0;i<2;i++){
 const x=.61+i*.33
 rod(steel,[x,3.4,0],[x,5.7-i*.37,0],.042)
 repeat(4,k=>rod(black,[x-.46,5.71-i*.37-.22*k,0],[x+.46,5.71-i*.37-.22*k,0],.018))
}
plate(tar,[0,1.97,1.39],[2.13,.62,.089],.04,[0,0,.096])
await save('ticket_office')

// The last patrol. A short-wheelbase flatbed, facing +Z with an empty cab.
const enamel=0x917147, soot=0x302c2b, ration=0x963e27
plate(black,[0,.67,0],[1.85,.32,4.52],.065)
for(const s of sides){
 for(const z of [-1.48,1.35])group([s*.99,.505,z],[0,s*H,0],()=>{
  disc(black,0,0,-.18,.48,.36)
  rim(soot,[0,0,.18],.395,.078)
  disc(steel,0,0,.186,.273,.037)
  disc(oxide,0,0,.228,.14,.065,8)
  repeat(8,(i,a)=>disc(edge,.2*C(a),.2*S(a),.223,.025,.029,6))
  repeat(22,(i,a)=>plate(soot,[.48*C(a),.48*S(a),0],[.057,.081,.343],0,[0,0,a]))
 })
 plate(enamel,[s*.94,1.14,1.56],[.47,.21,1.34],.065)
 rod(enamel,[s*.893,1.21,1.1],[s*.893,2.24,.73],.069)
 rod(enamel,[s*.9,1.18,-.53],[s*.9,2.23,-.53],.078)
 plate(oil,[s*.467,1.3,-.21],[.61,.71,.21],.08,[-.12,0,0])
 plate(steel,[s*1,.69,.15],[.45,.105,1.16])
 for(let j=0;j<3;j++)plate(j===1?oxide:steel,[s*.99,1.08+j*.19,-1.52],[.074,.161,1.81])
 for(const z of [-2.44,-1.51,-.67])rod(rust,[s,1,z],[s,1.64,z],.046)
 disc(black,s*.83,1.14,2.222,.183,.074)
 disc(s>0?bone:steel,s*.83,1.14,2.299,.14,.03)
}
plate(enamel,[0,1.14,1.61],[1.67,.52,1.31],.099)
plate(oxide,[0,1.448,1.63],[1.67,.056,1.21],.023)
plate(soot,[0,1.09,2.276],[1.22,.47,.092])
repeat(7,i=>plate(steel,[0,.912+i*.058,2.33],[1.14,.028,.062]))
plate(steel,[0,.691,2.37],[2.25,.193,.22],.036,[0,0,-.045])
plate(enamel,[0,2.26,.085],[2.052,.14,1.59],.062)
plate(oil,[0,1.211,-.54],[1.83,.85,.106])
plate(enamel,[-.918,1.209,.206],[.12,.714,1.46])
plate(black,[0,1.39,.86],[1.83,.23,.21])
rim(black,[.45,1.526,.504],.206,.025,[.57,0,0])
rod(steel,[.45,1.526,.504],[.45,1.325,.85],.041)
plate(steel,[0,.918,-1.5],[2.04,.17,2.05])
for(const s of sides){
 plate(oxide,[s*.68,1.2,-1.87],[.38,.42,.74],.048)
 plate(oil,[s*.68,1.22,-1.87],[.4,.45,.084])
}
plate(black,[0,2.36,.07],[.46,.076,.31])
rod(oxide,[0,2.39,.07],[0,2.62,.07],.151,.126)
await save('patrol')
// Origin is the forward hinge. The open door swings away from the seat.
plate(enamel,[0,1.186,-.69],[.127,.67,1.34],.043)
plate(ration,[0,1.208,-.69],[.139,.22,1.34])
plate(steel,[.079,1.392,-1.124],[.034,.049,.217],.01)
rod(enamel,[0,1.49,-1.32],[0,2.18,-1.32],.044)
rod(enamel,[0,2.18,-1.32],[0,2.18,-.31],.041)
rod(enamel,[0,2.18,-.31],[0,1.49,0],.041)
rod(steel,[.07,1.536,-.156],[.33,1.706,-.135],.024)
plate(oil,[.34,1.76,-.121],[.155,.237,.093],.03)
await save('patrol_door')
// Guardhouse with a punched-out window, stove chimney and broken gate arm.
plate(blue,[0,.345,0],[2.54,2.06,2.61])
plate(oil,[0,1.4,0],[2.65,.124,2.72])
for(const s of sides){
 for(const t of sides)rod(oxide,[s*1.17,1.4,t*1.21],[s*1.17,3.12,t*1.21],.084)
 plate(steel,[s*1.18,2.2,-.52],[.083,1.62,1.38])
 repeat(7,k=>plate(black,[s*1.228,1.73+k*.131,-.52],[.027,.068,1]))
 rod(oil,[s*.86,3.,1.25],[s*.86,4.31,1.25],.057)
}
plate(tar,[0,2.19,-1.24],[2.4,1.56,.081])
plate(oxide,[0,3.07,0],[3.25,.176,3.21])
repeat(16,i=>plate(i%4?steel:rust,[-1.5+.2*i,3.18,0],[.19,.063,3.16],0,[0,0,.16]))
plate(soot,[0,3.94,1.36],[4.32,1.17,.167],.06)
plate(ration,[0,3.672,1.45],[4.2,.38,.04])
rod(oil,[-.99,3.2,-.57],[-.99,4.84,-.57],.129)
rod(rust,[-.99,4.84,-.57],[-.99,4.98,-.57],.23,.03)
for(const s of sides)plate(edge,[s*1.09,1.17,1.32],[.164,.31,.046])
plate(soot,[1.72,.57,1.21],[.46,1.75,.52])
disc(oxide,1.72,1.25,1.5,.243,.12)
group([1.72,1.25,1.63],[0,0,-.38],()=>{
 repeat(6,i=>plate(i%2?ration:chalk,[.18+i*.372,0,0],[.372,.248,.12]))
 for(let i=0;i<3;i++)rod(chalk,[2.22,.082-i*.075,0],[2.47+.16*S(i*4),.1-i*.092,0],.051,.002,4)
})
await save('gatehouse')

// Aft crew compartment, built around two equipment rails on standard centres.
for(const s of sides){
 plate(oil,[s*.942,1.61,5.77],[.563,.41,1.72],.036)
 for(const z of [5.34,6.2]){
  plate(0x824133,[s*.95,1.875,z],[.596,.157,.834],.058)
  repeat(5,i=>plate(i===0?0x7c3626:0x934935,[s*1.141,2.14,z-.32+.16*i],[.154,.57,.163],.047,[0,0,s*-.124]))
  plate(steel,[s*.65,1.61,z],[.031,.32,.792],.012)
  plate(black,[s*.63,1.635,z],[.02,.09,.22])
  rod(brass,[s*.606,1.65,z-.084],[s*.606,1.65,z+.084],.017)
  for(const q of sides)rod(oil,[s*.71,1.94,z+.37*q],[s*1.14,2.38,z+.37*q],.022)
 }
 for(const y of [2.39,3.66]){
  plate(steel,[s*1.173,y,5.76],[.082,.084,1.83],.018)
  repeat(12,i=>rod(black,[s*1.124,y,4.994+i*.139],[s*1.135,y,4.994+i*.139],.019,.019,8))
 }
 for(const z of [4.92,6.61]){
  rod(oil,[s*1.177,2.4,z],[s*1.177,3.92,z],.043)
  rod(brass,[s*1.177,2.63,z],[s*1.177,2.94,z],.05)
 }
 plate(0x6d452c,[s*.889,3.67,5.76],[.64,.087,1.84])
 for(const z of [5.31,6.19]){
  plate(z<6?0x827451:0x466052,[s*.92,3.827,z],[.534,.224,.76],.077)
  for(const t of sides)plate(soot,[s*.92,3.836,z+t*.235],[.54,.224,.057],.017)
 }
 plate(blue,[s*1.337,1.83,5.77],[.118,.65,1.85],.039)
 repeat(8,i=>plate(soot,[s*1.4,1.79,5.13+i*.181],[.035,.42,.045],0,[.24,0,0]))
}
plate(0x763c2a,[0,1.415,5.753],[1.12,.025,1.913])
for(const z of [4.91,5.,6.51,6.6])plate(salt,[0,1.43,z],[1.11,.01,.032])
for(const z of [5.17,6.22]){
 plate(oil,[0,3.934,z],[.43,.096,.24],.033)
 plate(bone,[0,3.879,z],[.316,.046,.166],.022)
}
await save('crew_bay')
// The supply stop. An orange tarp, field set, enamel mugs and two fuel drums.
for(const s of sides)for(const t of sides){
 rod(steel,[s*2.38,-.67,t*1.68],[s*2.38,2.77,t*1.68],.059)
 rod(brass,[s*2.38,1.47,t*1.68],[s*2.38,1.81,t*1.68],.062)
}
for(const s of sides){
 plate(oxide,[s*1.26,3.08,0],[2.65,.084,3.78],0,[0,0,-s*.297])
 repeat(5,i=>plate(i%2?red:rust,[s*2.5,2.57,-1.5+i*.75],[.078,.33,.751],0,[0,0,.07*s]))
 rod(soot,[0,3.47,1.77],[s*2.48,2.73,1.77],.06)
 for(const t of sides)rod(steel,[s*1.51,-.35,t*.35],[s*1.51,1.,t*.35],.066)
}
plate(0x76412c,[0,1.,0],[3.68,.15,1.08],.045)
plate(blue,[0,.46,.08],[2.93,.92,.15])
plate(oil,[0,1.399,0],[1.23,.66,.57],.062)
plate(steel,[0,1.4,.29],[1.135,.55,.048])
disc(black,-.29,1.4,.33,.224,.024)
repeat(6,i=>plate(steel,[-.29,1.257+i*.056,.36],[.34,.017,.025]))
plate(black,[.242,1.51,.333],[.524,.157,.04])
plate(brass,[.234,1.51,.358],[.438,.049,.022])
repeat(3,i=>disc(i===0?red:oil,.087+i*.153,1.275,.33,.054,.073))
rod(steel,[.45,1.7,0],[.72,2.581,0],.017)
for(const s of sides){
 rod(s>0?rust:blue,[s*1.92,-.13,-.73],[s*1.92,1.15,-.73],.413)
 for(const y of [.15,.59,1.1])rim(steel,[s*1.92,y,-.73],.41,.027,[H,0,0])
 plate(blue,[s*1.119,1.24,0],[.61,.33,.51],.028)
 for(const q of sides)plate(black,[s*1.119+.2*q,1.24,0],[.046,.35,.548])
}
plate(blue,[0,2.75,1.82],[3.94,.584,.112],.055)
await save('relay_camp')
