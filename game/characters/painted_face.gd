extends RefCounted
## Front landmarks measured on the 1254 px paint sheets. Depth is in mm.
## Each row is y, half-width, mid-face depth, depth at the side of the jaw.
const ROWS := [
	[-55,310,80,0],[0,365,104,0],[80,398,123,0],[180,410,135,0],
	[315,405,140,0],[395,399,141,0],[455,401,141,0],[487,406,136,0],
	[513,410,134,0],[538,413,134,0],[565,414,134,0],[602,416,137,0],
	[650,415,138,0],[700,407,139,0],[742,398,139,0],[779,390,140,0],
	[805,385,140,0],[830,380,143,0],[865,374,146,1],[902,371,148,3],
	[923,368,149,6],[946,363,149,10],[978,354,149,14],[1020,329,144,21],
	[1058,289,140,31],[1110,226,143,48],[1160,169,142,70],
	[1190,125,138,86],[1210,88,131,97],[1220,49,123,104],[1226,1,114,113]
]
const Accessories := preload("res://game/characters/headwear.gd")

const K := preload("res://game/world/mesh_kit.gd")
const PORTRAITS := {
	"DOT": preload("res://assets/models/dot_portrait.res"),
	"WREN": preload("res://assets/models/wren_portrait.res"),
	"WALLY": preload("res://assets/models/wally_portrait.res")
}
const SHEETS := {
	"DOT": preload("res://assets/models/dot_ink.png"),
	"WREN": preload("res://assets/models/wren_ink.png"),
	"WALLY": preload("res://assets/models/wally_ink.png")
}
# Eye centres, half-width, level of the corners and brow height.
const EYES := {"DOT":Vector4(205,97,551,423),"WREN":Vector4(209,102,558,454),"WALLY":Vector4(190,94,495,395)}
const LIDS := {"DOT":Vector3(40,16,-11),"WREN":Vector3(49,25,-12),"WALLY":Vector3(40,11,2)}

static func width(role: String,y: float) -> float:
	if role=="WALLY": return 1.04-.02*bell((y-805.)/135.)+.16*smoothstep(925.,1200.,y)
	if role=="WREN": return 1.01+.022*bell((y-710.)/140.)-.049*smoothstep(855.,1170.,y)
	return 1.

static func bell(x: float) -> float:
	return exp(-x*x)

static func build(actor) -> ShaderMaterial:
	var role: String = actor.role
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/shaders/face_ink.gdshader")
	paint.set_shader_parameter("sheet",SHEETS[role])
	paint.set_shader_parameter("eye_shape",EYES[role])
	paint.set_shader_parameter("lid_shape",LIDS[role])
	paint.set_shader_parameter("center",627. if role=="DOT" else 632.)
	actor.head.position.y += .034
	actor.jaw.mesh = PORTRAITS[role]
	actor.jaw.material_override = paint

	_details(actor)
	return paint


static func _details(actor) -> void:
	var st := K.begin()
	var ink := Color("21171c")
	var gold := Color("d99338")
	var skin := Color("814328") if actor.role=="DOT" else Color("b16744") if actor.role=="WREN" else Color("bb7551")
	# Back of skull and the taper under the chin.
	for i in range(1,ROWS.size()):
		var strip := PackedVector3Array()
		for r in [ROWS[i-1],ROWS[i]]:
			for j in 25:
				var a := PI*j/24.
				var y := .123-(float(r[0])-535.)*.000245
				var radius := .13*smoothstep(-.05,.085,y)
				strip.append(Vector3(cos(a)*float(r[1])*width(actor.role,r[0])*.000245,y,-float(r[3])*.001+radius*sin(a)))
		for j in 24:
			K.quad(st,strip[j],strip[j+1],strip[j+26],strip[j+25],skin.darkened(.18),Vector3(cos(PI*j/24.),0,sin(PI*j/24.)))
	Accessories.ears(st,skin)
	if actor.role!="DOT":
		Accessories.build(actor,st,skin)
		actor.mount(actor.head,st)
		_scarf(actor)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 772
	actor.oval(st,Vector3(0,.175,.038),Vector3(.122,.135,.138),ink)
	# Grouped twists swept up to a tied puff.
	for i in 31:
		var a := TAU*i/31.
		var p := Vector3(.107*sin(a),.152+.097*cos(a),.011-.117*cos(a))
		for j in 7:
			var t := (j+1)/7.
			var q := Vector3(.126*sin(a)*(1.-.74*t*t),.21+.071*cos(a)+.066*t,.148*t-.099*cos(a)*(1.-t))
			var r := .016+.005*sin(PI*t)
			K.limb(st,p,q,r,r,8,ink.lightened(.023*(i%3)))
			actor.oval(st,q,Vector3(r,r,r),ink.lightened(rng.randf_range(.0,.063)))
			p = q
	actor.oval(st,Vector3(0,.26,.153),Vector3(.108,.098,.093),ink)
	for i in 44:
		var p := Vector3(sin(i*2.4),1.-i/22.,cos(i*2.4)).normalized()
		actor.oval(st,Vector3(0,.26,.153)+p*.086,Vector3(.029,.032,.032),ink.lightened(rng.randf_range(.0,.08)))
	for side: float in [-1.,1.]:
		for j in 5:
			var root := Vector3(side*.106,.174+j*.008,-.034+j*.01)
			Accessories.lock(st,root,root+Vector3(side*.012,-.05,-.029),Vector3(side*.096,.117-j*.007,-.056+j*.006),.0055,ink.lightened(.025*j))
		var ear := Vector3(side*.101,.101,.0)
		for j in 18:
			var a := TAU*j/18.
			var b := TAU*(j+1)/18.
			var stud := ear+Vector3(side*.007,-.043,-.008)
			K.limb(st,stud+Vector3(.01*cos(a),.015*sin(a),.008*cos(a)),stud+Vector3(.01*cos(b),.015*sin(b),.008*cos(b)),.0024,.0024,6,gold)
		# Smoked safety lenses recessed into two worn brass rims.
		var lens := Vector3(.055*side,.239,-.127)
		var axis := Vector3(side*.34,.22,-1).normalized()
		var tangent := Vector3.UP.cross(axis).normalized()
		var up := axis.cross(tangent)
		K.limb(st,lens-axis*.032,lens,.053,.051,24,Color("3e2924"))
		K.limb(st,lens,lens+axis*.009,.052,.051,24,gold)
		K.limb(st,lens+axis*.009,lens+axis*.011,.044,.043,24,ink)
		K.limb(st,lens+axis*.011,lens+axis*.012,.039,.039,24,Color("17414a"))
		for j in 3:
			var p := lens+axis*.013+up*(.024-j*.005)+tangent*.008
			K.limb(st,p-tangent*.014-up*.006,p+tangent*.014+up*.005,.0018,.0006,5,Color("90beb5"))
		for j in 8:
			var a := j*PI*.25
			var p := lens+(tangent*cos(a)+up*sin(a))*.047
			K.limb(st,p+axis*.008,p+axis*.011,.0024,.0024,6,ink)
		var buckle := Vector3(.121*side,.227,-.065)
		K.beam(st,lens+side*Vector3.RIGHT*.036,buckle,.03,Color("51362f"))
		K.beam(st,buckle,Vector3(.125*side,.215,.038),.03,Color("51362f"))
		K.beam(st,buckle+Vector3(.014*side,0,0),buckle+Vector3(.014*side,0,.022),.035,Color("b77735"))
		K.beam(st,buckle+Vector3(.02*side,0,0),buckle+Vector3(.02*side,0,.025),.022,ink)
	K.beam(st,Vector3(-.02,.239,-.142),Vector3(.02,.239,-.142),.017,ink)
	actor.mount(actor.head,st)
	_scarf(actor)


static func _scarf(actor) -> void:
	var st := K.begin()
	# Depth, height and bias vary around each fold.
	var rows := [
		[.069,.581,.024,"102329"],[.094,.58,.022,"265853"],
		[.119,.562,.024,"42857a"],[.138,.523,.019,"276865"],
		[.139,.511,.014,"113941"],[.158,.5,-.009,"276862"],
		[.165,.478,-.02,"2b7770"],[.159,.466,-.021,"112d30"],
		[.166,.449,-.02,"236365"],[.164,.429,-.019,"174e51"],
		[.154,.406,-.014,"102831"]
	]
	if actor.role=="WALLY":
		var dyes := ["3d2021","793936","bd6b4c","8b3729","56202a","9d483a","b3563e","612930","934535","7b3931","46222a"]
		for i in rows.size():
			rows[i][3] = dyes[i]
			rows[i][2] *= -.8
	if actor.role=="WREN":
		var dyes := ["231e34","453050","725580","563b61","33233d","664772","53375b","291b32","533856","462b49","231e34"]
		for i in rows.size():
			rows[i][3] = dyes[i]
			rows[i][1] -= .021
			rows[i][2] *= -.6
	var prev := PackedVector3Array()
	for row in rows:
		var ring := PackedVector3Array()
		for j in 40:
			var a := TAU*j/40.
			var front := maxf(0.,cos(a))
			var sag := (.60-float(row[1]))*(.35 if actor.role=="WALLY" else .55)*pow(front,4.)
			var radius := float(row[0])+.004*sin(3.*a+.7)+.004*sin(7.*a)
			var y := float(row[1])+float(row[2])*sin(a)-sag+.006*cos(4.*a-.5)
			ring.append(Vector3(radius*sin(a),y,-.012-(radius+.02*front)*cos(a)))
		if not prev.is_empty():
			for j in 40:
				var k := (j+1)%40
				var outward := Vector3(ring[j].x,.07 if row[1]>.53 else 0.,ring[j].z+.028)
				K.quad(st,prev[j],prev[k],ring[k],ring[j],Color(row[3]),outward)
				if row[1]==.523:
					K.limb(st,ring[j],ring[k],.0025,.0025,5,Color("c77b36"))
				if row[1]==.449:
					K.limb(st,ring[j],ring[j].lerp(ring[k],.48),.0014,.0014,5,Color("bf9658"))
		prev = ring
	actor.mount(actor.spine,st)
