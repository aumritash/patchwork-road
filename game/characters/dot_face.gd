extends RefCounted
## Front landmarks measured on Dot's 1254 px paint sheet. Depth is in mm.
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
const N := 64
const K := preload("res://game/world/mesh_kit.gd")
static var sculpt: ArrayMesh

static func bell(x: float) -> float:
	return exp(-x*x)

static func depth(x: float,y: float,r: Array) -> float:
	var u := absf(x)/float(r[1])
	var a := absf(x)
	var z := lerpf(r[3],r[2],pow(maxf(0.,1.-u*u),.46))
	# Orbital rim, cheek, muzzle and a rounded nasal bridge with flared wings.
	z += (10.*bell((y-434.)/51.)-9.*bell((y-527.)/56.))*bell((a-207.)/127.)
	z += 10.*bell((a-212.)/78.)*bell((y-536.)/36.)
	z += 12.*bell((a-251.)/122.)*bell((y-642.)/94.)
	z += 6.*bell((a-127.)/90.)*bell((y-882.)/115.)
	z += (19.*bell((y-627.)/158.)+29.*bell((y-729.)/66.))*bell(x/75.)
	z += 18.*bell((a-92.)/34.)*bell((y-759.)/40.)
	z += 5.*bell((y-904.)/32.)*bell(x/155.)+7.*bell((y-981.)/37.)*bell(x/141.)
	return z

static func surface(gap: float,rounding: float) -> Array:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var info := PackedVector2Array()
	var rings := 0
	var lip_start := 0
	for r in ROWS:
		var seam: bool = r[0]==946
		if seam: lip_start = v.size()
		for step in (6 if seam else 1):
			for j in N+1:
				var x := float(r[1])*sin(PI*(float(j)/N-.5))
				var lip := clampf((x-12.)/186.,-1.,1.)
				var weight := maxf(0.,1.-lip*lip)
				var y := float(r[0])
				var edge := 942.-13.*lip-14.*lip*lip-9.*pow(maxf(0.,lip),8.)
				y += (edge-946.)*bell((y-946.)/95.)*bell(x/305.)
				var f := float([0.,.08,.26,.78,.94,1.][step]) if seam else float(y>946.)
				var d := depth(x,y,r)
				var p := Vector3(-x*.000245,.123-(y-535.)*.000245,-d*.001)
				var mouth := bell((y-940.)/128.)
				p.x *= 1.-.36*rounding*mouth*weight
				p.z -= .009*rounding*mouth*weight
				p.y += gap*(.0035-.023*f)*weight*mouth
				p.y -= .009*gap*smoothstep(952.,1110.,y)
				p.z += .006*gap*smoothstep(992.,1200.,y)
				if seam and step in [1,2,3,4]:
					p.z += .004*gap*weight
				v.append(p)
				uv.append(Vector2(627.+x,y)/1254.)
				info.append(Vector2(f,weight))
				if rings>0 and j>0:
					var i := v.size()-1
					index.append_array(PackedInt32Array([i-N-2,i-N-1,i,i-N-2,i,i-1]))
			rings += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = index
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = info
	var normals := PackedVector3Array()
	for i in v.size():
		var left := i if i%(N+1)==0 else i-1
		var right := i if i%(N+1)==N else i+1
		var up := maxi(0,i-(N+1)) if i>N else i
		var down := i+N+1 if i+N+1<v.size() else i
		# Use adjacent skin normals across the split, even when the lips meet.
		if i>=lip_start and i<lip_start+6*(N+1):
			up = lip_start-(N+1)+i%(N+1)
			down = lip_start+6*(N+1)+i%(N+1)
		normals.append((v[down]-v[up]).cross(v[right]-v[left]).normalized())
	arr[Mesh.ARRAY_NORMAL] = normals
	return arr

static func build(actor) -> ShaderMaterial:
	if sculpt==null:
		sculpt = ArrayMesh.new()
		sculpt.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		var shapes: Array[Array] = []
		for pose in [["Speak",1.,0.],["Purse",.74,1.]]:
			sculpt.add_blend_shape(pose[0])
			var arr := surface(pose[1],pose[2])
			for attr in [Mesh.ARRAY_INDEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
				arr[attr] = null
			shapes.append(arr)
		sculpt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface(0.,0.),shapes)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/shaders/dot_ink.gdshader")
	paint.set_shader_parameter("sheet",preload("res://assets/models/dot_ink.png"))
	actor.head.position.y += .034
	actor.jaw.mesh = sculpt
	actor.jaw.material_override = paint

	_details(actor)
	return paint


static func _details(actor) -> void:
	var st := K.begin()
	var ink := Color("21171c")
	var gold := Color("d99338")
	var skin := Color("814328")
	# Back of skull and the taper under the chin.
	for i in range(1,ROWS.size()):
		var strip := PackedVector3Array()
		for r in [ROWS[i-1],ROWS[i]]:
			for j in 25:
				var a := PI*j/24.
				var y := .123-(float(r[0])-535.)*.000245
				var radius := .13*smoothstep(-.05,.085,y)
				strip.append(Vector3(cos(a)*float(r[1])*.000245,y,-float(r[3])*.001+radius*sin(a)))
		for j in 24:
			K.quad(st,strip[j],strip[j+1],strip[j+26],strip[j+25],skin.darkened(.18),Vector3(cos(PI*j/24.),0,sin(PI*j/24.)))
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
		var ear := Vector3(side*.101,.101,.0)
		actor.oval(st,ear,Vector3(.018,.037,.023),skin)
		actor.oval(st,ear+Vector3(side*.009,.004,-.009),Vector3(.009,.021,.013),Color("4b241d"))
		for j in 18:
			var a := TAU*j/18.
			var b := TAU*(j+1)/18.
			var stud := ear+Vector3(side*.007,-.043,-.008)
			K.limb(st,stud+Vector3(.01*cos(a),.015*sin(a),.008*cos(a)),stud+Vector3(.01*cos(b),.015*sin(b),.008*cos(b)),.0024,.0024,6,gold)
		var helix := ear+Vector3(.018*side,.006,-.005)
		for j in 7:
			var a := j*.67-.9
			var b := a+.67
			K.limb(st,helix+Vector3(0,.022*sin(a),.014*cos(a)),helix+Vector3(0,.022*sin(b),.014*cos(b)),.003,.003,6,Color("a85c33"))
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
	var prev := PackedVector3Array()
	for row in rows:
		var ring := PackedVector3Array()
		for j in 40:
			var a := TAU*j/40.
			var front := maxf(0.,cos(a))
			var sag := (.60-float(row[1]))*.55*pow(front,4.)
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
