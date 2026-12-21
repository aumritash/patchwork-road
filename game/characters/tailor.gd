extends RefCounted
const K := preload("res://game/world/mesh_kit.gd")
const BRASS := Color("d89840")
const THREAD := Color("eac890")
const SOLE := Color("241d25")
const LEATHER := Color("5b3329")
const TEAL := Color("1c6866")

# Sample the pattern with a cubic curve. Interpolate offsets independently
# from circumference so compression pleats can cross a seam diagonally.
static func sample(rows:Array,count:int) -> Array:
	var out := []
	for i in rows.size()-1:
		for k in count:
			var row := []
			for j in 4:
				row.append(cubic_interpolate(rows[i][j],rows[i+1][j],rows[maxi(i-1,0)][j],rows[mini(i+2,rows.size()-1)][j],float(k)/count))
			out.append(row)
	out.append(rows[-1])
	return out

static func torso(st:SurfaceTool,actor,dye:Color,trim:Color):
	var dot:bool = actor.role=="DOT"
	var w:bool = actor.role=="WALLY"
	var pattern := [[-.085,.198,.14,.016],[-.025,.232,.162,.012],[.062,.206,.146,.008],[.135,.19,.131,0],[.25,.213,.163,-.008],[.335,.23,.163,-.004],[.414,.229,.133,.012],[.465,.203,.121,.01],[.506,.129,.101,0],[.538,.075,.074,0]]
	if w: pattern = [[-.105,.215,.17,.015],[.005,.253,.195,0],[.173,.268,.219,-.018],[.31,.262,.184,-.014],[.408,.236,.166,0],[.48,.177,.134,.012],[.53,.091,.088,0]]
	elif not dot: pattern = [[-.127,.241,.185,.008],[-.102,.247,.181,.004],[-.057,.238,.175,.002],[.049,.232,.171,0],[.21,.215,.16,0],[.35,.217,.149,.008],[.43,.196,.14,.01],[.498,.145,.105,0],[.53,.081,.077,0]]
	var prev := PackedVector3Array()
	var last := Vector3.ZERO
	var zip := Vector3.ZERO
	for row in sample(pattern,4):
		var y:float = row[0]
		var ring := PackedVector3Array()
		for j in 48:
			var a := TAU*j/48.
			var crease := (.004*sin(8.*a+5.*y)+.003*sin(12.*a-y*6.))*(1.-smoothstep(.21,.45,y))
			crease += .007*sin(y*90.+sin(a*3.)*2.)*exp(-pow((y-.122)/.071,2.))
			var drop := .009*cos(a*2.)+.005*sin(3.*a)
			ring.append(Vector3(sin(a)*(row[1]+crease),y-drop*(1.-smoothstep(.04,.2,y)),row[3]-cos(a)*(row[2]+crease)))
		if not prev.is_empty():
			for j in 48:
				var k := (j+1)%48
				var a := TAU*(j+.5)/48.
				var color := dye
				if not w and not dot and y<-.082: color = trim if y<-.093 else THREAD
				if dot and cos(a)<-.25 and y>.36: color = Color("96382a")
				if not dot and not w and cos(a)<-.2 and y>.29: color = Color("da762a")
				K.quad(st,prev[j],prev[k],ring[k],ring[j],color,Vector3(sin(a),0,-cos(a)))
			if not w and y<.437:
				var here := ring[0]+Vector3.FORWARD*.005
				if zip!=Vector3.ZERO:
					K.limb(st,zip,here,.006,.006,6,SOLE)
					K.limb(st,zip+Vector3.FORWARD*.005,here+Vector3.FORWARD*.005,.002,.002,5,BRASS)
				zip = here
			if y<.465:
				var back := ring[24]+Vector3.BACK*.002
				if last!=Vector3.ZERO: K.limb(st,last,back,.002,.002,5,dye.darkened(.26))
				last = back
		prev = ring
	if dot:
		actor.loft(st,[[.009,.238,.168,.008],[.016,.24,.171,.008],[.069,.219,.158,.004],[.075,.216,.154,.004]],LEATHER,36)
		buckle(st,Vector3(0,.044,-.17),.037,.022)
		for side in [-1.,1.]:
			pocket(st,Vector3(.156*side,.005,-.131),.101,.12,side*.53,Color("65362a"))
		for i in 3:
			var p := Vector3(.134+i*.016,.057,-.154+i*.009)
			K.limb(st,p,p+Vector3(.01,.061+.012*i,.008),.007,.006,7,BRASS if i==1 else TEAL)
		pocket(st,Vector3(-.093,.286,-.154),.109,.098,-.36,Color("973a29"))
		for i in 2:
			var top := Vector3(-.126+i*.021,.347,-.157-i*.009)
			K.limb(st,top,top+Vector3.UP*(.053-i*.024),.007,.006,6,THREAD if i else BRASS)
		# Reinforced shoulder yoke with a double row of stitching.
		for j in 26:
			var x:float = (j-13)*.014
			var p := Vector3(x,.368-.057*cos(9.*x),.015+.161*sqrt(1.-pow(x/.233,2.)))
			K.limb(st,p,p+Vector3(.008,0,-x*.043),.002,.002,5,THREAD)
	elif not w:
		for side in [-1.,1.]:
			pocket(st,Vector3(side*.126,.036,-.154),.132,.127,side*.49,Color("d67d24"))
		# Wren takes her pack off in the cab.
		if actor.pose!="stand": return
		pocket(st,Vector3(0,.154,.209),.304,.274,PI,Color("703c30"))
		K.limb(st,Vector3(-.176,.302,.202),Vector3(.176,.302,.202),.038,.038,16,THREAD)
		for x in [-.097,.097]:
			K.limb(st,Vector3(x-.012,.302,.202),Vector3(x+.012,.302,.202),.041,.041,16,LEATHER)
			K.beam(st,Vector3(x,.307,.253),Vector3(x,.093,.255),.019,LEATHER)
			buckle(st,Vector3(x,.144,.265),.018,.015)
			K.beam(st,Vector3(x,.464,-.107),Vector3(x,.166,-.164),.022,LEATHER)
			K.beam(st,Vector3(x,.464,.104),Vector3(x,.245,.186),.024,LEATHER)

static func buckle(st:SurfaceTool,p:Vector3,x:float,y:float):
	for s in [-1.,1.]:
		K.beam(st,p+Vector3(-x,y*s,0),p+Vector3(x,y*s,0),.006,BRASS)
		K.beam(st,p+Vector3(x*s,-y,0),p+Vector3(x*s,y,0),.006,BRASS)
	K.beam(st,p,p+Vector3.RIGHT*x,.004,BRASS)

static func pocket(st:SurfaceTool,p:Vector3,w:float,h:float,angle:float,dye:Color):
	var xf := Transform3D(Basis(Vector3.UP,-angle),p)
	var prev := PackedVector3Array()
	for row in [[-.51,.76,.47],[-.45,.96,.92],[-.34,1.,1.],[.23,1.,1.],[.34,1.05,1.14],[.53,.97,.83]]:
		var ring := PackedVector3Array()
		for j in 24:
			var a := TAU*j/24.
			ring.append(xf*Vector3(signf(sin(a))*pow(absf(sin(a)),.42)*w*.5*row[1],row[0]*h,-signf(cos(a))*pow(absf(cos(a)),.42)*w*.157*row[2]))
		if prev.size()>0:
			for j in 24:
				var k := (j+1)%24
				var a := TAU*(j+.5)/24.
				K.quad(st,prev[j],prev[k],ring[k],ring[j],dye.lightened(.09) if row[0]>.24 else dye,xf.basis*Vector3(sin(a),0,-cos(a)))
		if row[0]==-.51 or row[0]==.53:
			for j in 24: K.tri(st,ring[j],ring[(j+1)%24],xf*Vector3(0,row[0]*h,0),dye,Vector3.UP*row[0])
		prev = ring
	for i in 9:
		var a := Vector3(w*(i-4)*.09,h*.317,-w*.179)
		K.limb(st,xf*a,xf*(a+Vector3.RIGHT*w*.048),.0014,.0014,4,THREAD)
	K.limb(st,xf*Vector3(0,.27*h,-w*.16),xf*Vector3(0,.27*h,-w*.2),.008,.008,9,BRASS)

static func boot(st:SurfaceTool,foot:Vector3,side:float,role:String):
	var upper := Color("683928") if role=="DOT" else TEAL if role=="WREN" else Color("413039")
	var sole := Color("32232a") if role!="WREN" else Color("ad612c")
	var last := PackedVector3Array()
	for row in [[-.112,.077,.139,-.054],[-.102,.085,.151,-.058],[-.078,.086,.151,-.058],[-.07,.085,.149,-.058],[-.062,.08,.146,-.058],[-.029,.079,.14,-.052],[-.005,.074,.123,-.04],[.018,.071,.097,-.022],[.054,.067,.074,-.003],[.086,.073,.075,0],[.102,.071,.072,0],[.133,.077,.081,0],[.145,.08,.083,0],[.158,.081,.084,0]]:
		var ring := PackedVector3Array()
		for j in 28:
			var a := TAU*j/28.
			var x:float = signf(sin(a))*pow(absf(sin(a)),.79)*row[1]*(1.+.09*cos(a))
			var z:float = row[3]-row[2]*signf(cos(a))*pow(absf(cos(a)),.74)
			ring.append(foot+Vector3(x-side*z*.065,row[0],z))
		for j in 28:
			var k := (j+1)%28
			if last.is_empty():
				K.tri(st,ring[j],ring[k],foot+Vector3.DOWN*.112,sole,Vector3.DOWN)
				continue
			var a := TAU*(j+.5)/28.
			var col := upper
			if row[0]<=-.078: col = sole
			elif row[0]==-.07 or row[0]>=.145: col = BRASS if role=="WREN" else upper.lightened(.22)
			elif cos(a)>.62 and row[0]<.008: col = upper.darkened(.26)
			K.quad(st,last[j],last[k],ring[k],ring[j],col,Vector3(sin(a),0,-cos(a)))
		last = ring
	for j in 7:
		K.box(st,Transform3D(Basis(),foot+Vector3(0,-.115,.059-j*.038)),Vector3(.121,.009,.021),sole)
	for j in 4:
		for s in [-1.,1.]:
			var a := foot+Vector3(s*.034,j*.022+.004,-.144+.045*minf(1.,j*.55)+.009*j)
			var b := a+Vector3(-s*.068,.019,.018 if j<2 else .005)
			K.limb(st,a,b,.0035,.0035,6,THREAD)
			K.limb(st,a,a+Vector3.FORWARD*.006,.006,.006,7,BRASS)

static func apron(st:SurfaceTool,standing:bool):
	var prev := PackedVector3Array()
	var rows := [[-.246,.292,.237,0],[-.234,.293,.237,0],[-.207,.288,.232,0],[-.145,.281,.23,0],[-.042,.275,.226,0],[.047,.279,.231,-.009],[.136,.287,.241,-.015],[.19,.29,.242,-.015],[.239,.287,.232,-.014],[.279,.284,.219,-.014],[.297,.292,.221,-.012],[.313,.289,.218,-.012]]
	for row in sample(rows,3):
		var y:float = row[0]
		if not standing and y<-.019: continue
		var ring := PackedVector3Array()
		for j in 64:
			var a := TAU*j/64.
			var fold := (.008*cos(9.*a+.61)+.004*sin(a*15.+y*3.))*(1.-smoothstep(-.245,.158,y))
			var sag := .015*(1.-cos(2.*a))+.006*sin(3.*a)
			ring.append(Vector3((row[1]+fold)*sin(a),y-sag,row[3]-(row[2]+fold)*cos(a)))
		if not prev.is_empty():
			for j in 64:
				var a := TAU*j/64.
				var k := (j+1)%64
				var col := Color("9d4738").darkened(.069 if j%4==0 else 0.)
				if y>.282 or y<-.228: col = Color("72352e")
				K.quad(st,prev[j],prev[k],ring[k],ring[j],col,Vector3(sin(a),0,-cos(a)))
				if absf(y-.297)<.001 or absf(y+.234)<.001:
					K.limb(st,ring[j],ring[k],.002,.002,5,THREAD)
		prev = ring
	# The same strawberry cone as the cap, chain-stitched on the bib.
	var p := Vector3(.089,.181,-.249)
	var front := Vector3(.25,0,-1).normalized()
	K.tri(st,p+Vector3(-.03,0,-.008),p+Vector3(.03,0,.008),p+Vector3.DOWN*.058,BRASS,front)
	K.limb(st,p,p+front*.008,.034,.033,19,Color("ed9782"))
	K.limb(st,p+Vector3.UP*.031,p+Vector3.UP*.031+front*.009,.012,.012,9,Color("b32e31"))
