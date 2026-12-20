extends Node3D
const K := preload("res://game/world/mesh_kit.gd")
const RED := Color("ad3927")
const TEAL := Color("276666")
const BLACK := Color("2c2327")
const MILK := Color("f2d5a0")
const BRASS := Color("df9240")
const WHITE := Color("ffe5a4")
const CHROME := Color("827973")
const FONT := preload("res://assets/fonts/bowlby_one_sc/BowlbyOneSC-Regular.ttf")
const PIE := Vector3(-1.715,1.37,4.13)
var lamp := OmniLight3D.new()
var finish := ShaderMaterial.new()
var st := K.begin()
var lit := K.begin()
var walls := StaticBody3D.new()
var cord := MeshInstance3D.new()
var glove := Node3D.new()
var sleeve := Node3D.new()
var rest := Vector3.ZERO
var last_tip := Vector3.ZERO
var handset := Node3D.new()
var can := Node3D.new()
var bulb := OmniLight3D.new()
var game


func box(p: Vector3, size: Vector3, c: Color, solid := false, glow := false) -> void:
	K.box(lit if glow else st,Transform3D(Basis(),p),size,c)
	if solid: obstacle(p,size)


func obstacle(p: Vector3,size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = p
	walls.add_child(col)
	var world := to_global(p)
	var count := ceili(maxf(size.x,size.z))
	for i in count:
		var t := (i+.5)/count-.5
		game.solids.add(Vector3(world.x+size.x*t if size.x>size.z else world.x,world.z+size.z*t if size.z>size.x else world.z,maxf(.63,minf(size.x,size.z)*.5)))


func label(words: String,p: Vector3,scale_px: float,c := WHITE, angle := 0.) -> Label3D:
	var l := Label3D.new()
	l.font = FONT
	l.render_priority = 12
	l.text = words
	l.font_size = 92
	l.pixel_size = scale_px/92.
	l.position = p
	l.rotation.y = angle
	l.modulate = c
	l.outline_size = 0
	l.double_sided = false
	l.visibility_range_end = 300. if scale_px>.35 else 35.
	add_child(l)
	return l


func mount(parent: Node3D, surface: SurfaceTool, glow := false) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = K.finish(surface,K.glow() if glow else finish)
	if glow: mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


func build(scene) -> void:
	game = scene
	finish.shader = preload("res://game/shaders/patina.gdshader")
	finish.set_shader_parameter("enamel",1.)
	add_child(walls)
	# Weathered diner with an open central door and a checkerboard floor.
	box(Vector3(0,-.055,4),Vector3(14.,.12,18.),Color("967761"))
	for i in 16:
		for j in 10:
			box(Vector3((i-7.5)*.75,.018,(j-4.5)*.76),Vector3(.742,.028,.752),MILK if (i+j)%2 else TEAL)
	box(Vector3(0,1.92,-3.95),Vector3(12.,3.9,.2),MILK,true)
	for s: float in [-1.,1.]:
		box(Vector3(s*6.,1.92,0),Vector3(.2,3.9,8.),MILK,true)
		box(Vector3(s*3.64,.53,4.),Vector3(4.8,1.06,.2),TEAL,true)
		box(Vector3(s*3.64,3.42,4.),Vector3(4.8,.76,.25),TEAL)
		for j in 6:
			box(Vector3(s*(1.24+j*.95),1.98,4.),Vector3(.09,3.96,.17),RED)
		box(Vector3(s*3.65,1.04,4.),Vector3(4.89,.12,.42),RED)
		box(Vector3(s*5.87,1.03,0),Vector3(.095,.14,7.83),RED)
		for j in 18:
			box(Vector3(s*(1.36+j*.26),2.84,4.29),Vector3(.253,.37,.65),RED if j%2 else MILK)
	box(Vector3(0,3.48,4.),Vector3(2.5,.82,.28),BLACK)
	label("OPEN",Vector3(0,3.4,4.16),.46,Color("ff9054"))
	box(Vector3(0,4.,0),Vector3(12.8,.38,9.),TEAL)
	box(Vector3(0,4.24,0),Vector3(13.,.12,9.2),RED)
	box(Vector3(0,1.08,-3.82),Vector3(12.,.12,.08),RED)
	label("COFFEE    /    PIE    /    GAS",Vector3(-1.5,2.73,-3.82),.39,RED)
	for i in 2:
		box(Vector3(-3.6+i*7.2,3.75,0),Vector3(2.3,.075,.25),WHITE,false,true)
	# Lamps and a deep canopy covering the two pump islands.
	for z in [3.,10.]:
		box(Vector3(-10.,2.7,z),Vector3(.28,5.4,.28),TEAL,true)
		_pump(Vector3(-10.,0,z+1.))
	box(Vector3(-9.3,5.31,6.3),Vector3(9.,.42,16.),RED)
	box(Vector3(-9.3,5.09,6.3),Vector3(9.1,.11,16.12),MILK)
	box(Vector3(-9.3,5.58,6.3),Vector3(9.17,.16,16.22),TEAL)
	for i in 12:
		box(Vector3(-13.91,5.89,-1.+i*1.32),Vector3(.05,.63,.038),CHROME)
	for x: float in [-11.5,-7.5]:
		for at_z: float in [1.8,6.4,11.]:
			box(Vector3(x,5.,at_z),Vector3(.27,.083,2.29),WHITE,false,true)
	for z in [2.,10.]:
		box(Vector3(-9.3,4.94,z),Vector3(9.12,.16,.15),TEAL)
	# Roadside pylon, readable coming over the crest.
	box(Vector3(-14.,5.,17.),Vector3(.53,10.,.53),TEAL,true)
	for i in 4:
		box(Vector3(-14.,3.+i*1.3,17.),Vector3(.57,.32,.57),MILK)
	box(Vector3(-14.,10.6,17.),Vector3(9.8,4.6,.57),TEAL)
	box(Vector3(-14.,10.6,17.33),Vector3(9.43,4.23,.12),RED)
	label("LAST STOP",Vector3(-14.,11.1,17.425),1.28)
	label("FUEL    •    24 HRS",Vector3(-14.,9.46,17.425),.59)
	for i in 23:
		for y in [8.52,12.69]:
			if i not in [4,18,19]:
				K.limb(lit,Vector3(-18.58+i*.413,y,17.41),Vector3(-18.58+i*.413,y,17.5),.067,.061,7,WHITE)
	label("LAST STOP",Vector3(-9.3,5.91,14.29),1.06)
	box(Vector3(-9.3,5.97,14.12),Vector3(8.3,1.64,.29),TEAL)
	label("LAST STOP",Vector3(-13.93,5.99,6.3),1.,MILK,-PI/2)
	box(Vector3(-13.76,5.98,6.3),Vector3(.26,1.56,9.),TEAL)
	_counter()
	_fuel_can()
	mount(self,st)
	mount(self,lit,true)
	for i in 2:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(-3.+6.*i,3.36,.12)
		lamp.light_color = Color("ffc67d")
		lamp.light_energy = 2.6
		lamp.omni_range = 6.
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 38.
		add_child(lamp)


func _pump(p: Vector3) -> void:
	box(p+Vector3.UP*.12,Vector3(1.45,.24,1.24),CHROME)
	box(p+Vector3.UP*.98,Vector3(.96,1.91,.74),RED,true)
	box(p+Vector3.UP*1.57,Vector3(1.04,.84,.8),MILK)
	box(p+Vector3(0,1.59,.42),Vector3(.82,.49,.04),BLACK)
	label("0  0  0  9",p+Vector3(0,1.62,.454),.117)
	label("REGULAR",p+Vector3(0,.81,.38),.125)
	K.limb(lit,p+Vector3.UP*2.01,p+Vector3.UP*2.46,.23,.23,14,WHITE)
	var prev := p+Vector3(.48,1.65,0)
	for i in 17:
		var t := i/16.
		var q := p+Vector3(.49+.42*sin(PI*t),1.65-1.37*sin(PI*t)-.36*t,.31*t)
		K.limb(st,prev,q,.033,.033,6,BLACK)
		prev = q


func _fuel_can() -> void:
	add_child(can)
	can.position = Vector3(-10.62,.24,11.38)
	label("FUEL",Vector3(-10.62,.59,11.524),.092,BLACK).reparent(can)
	var metal := K.begin()
	K.box(metal,Transform3D(Basis(),Vector3.UP*.3),Vector3(.44,.59,.26),BRASS)
	K.beam(metal,Vector3(-.14,.64,0),Vector3(.12,.64,0),.065,BLACK)
	for s: float in [-1.,1.]:
		K.beam(metal,Vector3(s*.15,.08,.136),Vector3(-s*.15,.47,.136),.025,RED)
	mount(can,metal)


func _counter() -> void:
	box(Vector3(.2,.5,-1.04),Vector3(9.9,1.,1.),RED,true)
	box(Vector3(.2,1.04,-1.04),Vector3(10.2,.116,1.21),MILK)
	for i in 5:
		var p := Vector3(i*1.28-4.1,0,.51)
		K.cylinder(st,Transform3D(Basis(),p),.32,.19,.08,12,CHROME)
		K.limb(st,p,p+Vector3.UP*.67,.064,.07,10,CHROME)
		K.cylinder(st,Transform3D(Basis(),p+Vector3.UP*.65),.28,.29,.13,16,TEAL)
		obstacle(p+Vector3.UP*.37,Vector3(.41,.71,.4))
	# An abandoned cup and an old valve radio.
	_window_display()
	var mug := Vector3(1.09,1.105,-.75)
	K.cylinder(st,Transform3D(Basis(),mug),.096,.11,.22,14,TEAL,BLACK)
	box(Vector3(-2.9,1.47,-1.),Vector3(1.4,.72,.76),Color("704134"))
	for j in 10:
		box(Vector3(-3.48+j*.067,1.47,-.61),Vector3(.036,.53,.04),BLACK)
	box(Vector3(-2.54,1.57,-.606),Vector3(.48,.19,.04),WHITE,false,true)
	label("FM  9",Vector3(-2.54,1.57,-.575),.104,BLACK)
	# Paper menus, two pendant shades, a clock and tins along the back wall.
	for x: float in [-3.6,2.]:
		var top := Vector3(x,3.72,-1.04)
		K.limb(st,top,top-Vector3.UP*.89,.018,.018,7,BLACK)
		K.cylinder(st,Transform3D(Basis(),top-Vector3.UP*1.05),.39,.119,.26,16,RED)
		K.cylinder(lit,Transform3D(Basis(),top-Vector3.UP*1.098),.176,.19,.063,12,WHITE)
		box(Vector3(x,1.48,-3.64),Vector3(3.15,.087,.44),BLACK)
		for j in 8:
			var at := Vector3(x-1.36+j*.38,1.53,-3.59)
			K.cylinder(st,Transform3D(Basis(),at),.137,.137,.35,9,CHROME)
			K.cylinder(st,Transform3D(Basis(),at+Vector3.UP*.027),.141,.141,.29,9,[RED,BRASS,TEAL][j%3])
	box(Vector3(3.8,2.77,-3.75),Vector3(3.4,1.48,.1),RED)
	box(Vector3(3.8,2.77,-3.68),Vector3(3.25,1.33,.08),BLACK)
	label("HOT PLATES",Vector3(3.8,3.13,-3.62),.29)
	label("SOUP   35¢      PIE   20¢",Vector3(3.8,2.72,-3.62),.173)
	label("COFFEE   10¢",Vector3(3.8,2.36,-3.62),.185)
	var hub := Vector3(-.33,1.89,-3.71)
	K.limb(st,hub,hub+Vector3.BACK*.09,.425,.425,24,RED)
	K.limb(st,hub+Vector3.BACK*.09,hub+Vector3.BACK*.109,.368,.368,24,MILK)
	for i in 12:
		var hand := Vector3.UP.rotated(Vector3.BACK,TAU*i/12.)
		K.beam(st,hub+Vector3.BACK*.12+hand*.29,hub+Vector3.BACK*.12+hand*.345,.021,BLACK)
	K.beam(st,hub+Vector3.BACK*.13,hub+Vector3(.07,.279,.13),.034,BLACK)
	K.beam(st,hub+Vector3.BACK*.13,hub+Vector3(-.182,.079,.13),.039,RED)
	# Desk phone with a ten-hole dial and coiled cord.
	var phone := Vector3(3.24,1.1,-.91)
	box(phone+Vector3.UP*.15,Vector3(.71,.32,.55),TEAL)
	K.limb(st,phone+Vector3(0,.16,.28),phone+Vector3(0,.16,.3),.15,.15,16,BRASS)
	for j in 10:
		var v := phone+Vector3(.11*cos(TAU*j/10.),.16+.11*sin(TAU*j/10.),.301)
		K.limb(st,v,v+Vector3.BACK*.012,.021,.021,7,BLACK)
	add_child(handset)
	handset.position = phone+Vector3.UP*.414
	var bakelite := K.begin()
	K.limb(bakelite,Vector3.LEFT*.34,Vector3.RIGHT*.34,.061,.061,10,BLACK)
	for s: float in [-1.,1.]:
		K.limb(bakelite,Vector3(s*.3,.04,0),Vector3(s*.3,-.096,0),.082,.116,12,BLACK)
	mount(handset,bakelite)
	rest = handset.position
	add_child(cord)
	handset.add_child(glove)
	add_child(sleeve)
	var leather := K.begin()
	var hide_color := Color("754b30")
	K.box(leather,Transform3D(Basis(),Vector3(.042,.025,.085)),Vector3(.213,.123,.082),hide_color)
	for i in 4:
		var x := -.068+.047*i
		var a := Vector3(x,.028,.099)
		var b := Vector3(x,.097,.041)
		var c := Vector3(x,.091,-.045)
		K.limb(leather,a,b,.026,.025,8,hide_color)
		K.limb(leather,b,c,.025,.023,8,Color("966343"))
		K.limb(leather,c,Vector3(x,-.012,-.077),.023,.021,8,hide_color)
	K.limb(leather,Vector3(.111,.018,.103),Vector3(-.028,-.056,.086),.04,.031,9,Color("966343"))
	mount(glove,leather)
	var coat := K.begin()
	K.limb(coat,Vector3.ZERO,Vector3.BACK,.09,.153,12,Color("353935"))
	K.limb(coat,Vector3.ZERO,Vector3.BACK*.12,.102,.109,12,BLACK)
	K.limb(coat,Vector3.BACK*.08,Vector3.BACK*.103,.111,.112,12,BRASS)
	mount(sleeve,coat)
	glove.hide()
	sleeve.hide()
	bulb.light_color = Color("ff420b")
	bulb.omni_range = 1.
	bulb.position = phone+Vector3(0,.53,.35)
	bulb.hide()
	add_child(bulb)
	label("LOCAL CALLS   10¢",phone+Vector3(0,-.32,.44),.115)


func _window_display() -> void:
	var base := PIE-Vector3.UP*.27
	box(base-Vector3.UP*.05,Vector3(.91,.1,.83),TEAL)
	box(base+Vector3(0,-.135,.4),Vector3(.87,.19,.04),RED)
	label("CHERRY   20¢",base+Vector3(0,-.135,.425),.109)
	K.cylinder(st,Transform3D(Basis(),base),.36,.375,.044,32,BRASS)
	K.cylinder(st,Transform3D(Basis(),base+Vector3.UP*.044),.32,.347,.046,32,MILK)
	var a := base+Vector3(-.29,.09,.04)
	var b := base+Vector3(.19,.09,-.204)
	var c := base+Vector3(.226,.09,.18)
	for layer in [[.0,.037,"bc6425"],[.037,.133,"930e24"],[.133,.158,"ffac46"]]:
		var low := Vector3.UP*float(layer[0])
		var high := Vector3.UP*float(layer[1])
		var col := Color(str(layer[2]))
		K.tri(st,a+high,b+high,c+high,col,Vector3.UP)
		for edge in [[a,b,Vector3.FORWARD],[b,c,Vector3.RIGHT],[c,a,Vector3.BACK]]:
			K.quad(st,edge[0]+low,edge[1]+low,edge[1]+high,edge[0]+high,col,edge[2])
	for i in 9:
		var crust := b.lerp(c,i/8.)+Vector3.UP*.15
		K.limb(st,crust-Vector3.UP*.046,crust+Vector3.UP*.046,.043,.034,7,Color("cc6423"))
		var cherry := a.lerp(c,(i+1)/10.)+Vector3.UP*.062
		K.limb(st,cherry,cherry+Vector3.UP*(.055 if i%2 else .068),.032,.026,9,Color("e02432"))
	for i in 5:
		var t := .18+i*.157
		K.limb(st,a.lerp(b,t)+Vector3.UP*.16,a.lerp(c,t+.11)+Vector3.UP*.16,.014,.014,7,MILK)
	# A clear bell jar with a rolled lip and brass handle.
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.63,.91,1.,.23)
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.roughness = .12
	var dome := K.begin()
	for i in 32:
		var u := Vector3.BACK.rotated(Vector3.UP,TAU*i/32.)
		var v := u.rotated(Vector3.UP,TAU/32.)
		var profiles := [Vector2(.36,.06),Vector2(.36,.31),Vector2(.34,.39),Vector2(.28,.46),Vector2(.19,.5),Vector2(0,.52)]
		for j in 5:
			var lo: Vector2 = profiles[j]
			var hi: Vector2 = profiles[j+1]
			var p := base+Vector3.UP*lo.y
			var q := base+Vector3.UP*hi.y
			K.quad(dome,p+u*lo.x,p+v*lo.x,q+v*hi.x,q+u*hi.x,MILK,u+Vector3.UP*j)
			if j==0:
				K.limb(st,p+u*.36,p+v*.36,.008,.008,5,CHROME)
			if (i==28 and j in [1,2,3]) or (i==3 and j==1):
				K.limb(lit,p+u*(lo.x+.003),q+u*(hi.x+.003),.009,.006,6,WHITE)
	var cover := MeshInstance3D.new()
	cover.mesh = K.finish(dome,glass)
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cover)
	K.cylinder(st,Transform3D(Basis(),base+Vector3.UP*.51),.047,.078,.081,14,BRASS)
	K.cylinder(st,Transform3D(Basis(),base+Vector3.UP*1.08),.2,.07,.15,16,RED)
	box(base+Vector3.UP*1.28,Vector3(.04,.16,.04),BLACK)
	box(base+Vector3.UP*1.055,Vector3(.145,.065,.145),WHITE,false,true)
	lamp.position = base+Vector3(.0,.88,.23)
	lamp.light_color = Color("ffbd68")
	lamp.omni_range = 1.48
	add_child(lamp)


func _process(_dt: float) -> void:
	if not visible: return
	var ms := Time.get_ticks_msec()%7100
	lamp.light_energy = .2 if ms<65 or (ms>160 and ms<205) else 1.15
	var tip := handset.transform * Vector3(.355,-.04,.018)
	if tip.distance_squared_to(last_tip) > .000001:
		last_tip = tip
		var cable := K.begin()
		var prev := tip
		var socket := rest+Vector3(.34,-.22,.21)
		for i in range(1,25):
			var point := tip.bezier_interpolate(tip+Vector3(.28,-.24,.42),socket+Vector3(.17,-.24,.61),socket,i/24.)
			K.limb(cable,prev,point,.017,.017,7,BLACK)
			prev = point
		cord.mesh = K.finish(cable,finish)
	var cam := get_viewport().get_camera_3d()
	var held := handset.position != rest and cam != null and cam.global_position.distance_to(handset.global_position)<2.6
	glove.visible = held
	sleeve.visible = held
	if held:
		var wrist := handset.position+Vector3(.113,.008,.093)
		var reach := to_local(cam.global_transform * Vector3(.44,-.59,-.24))-wrist
		var direction := Basis.looking_at(-reach,Vector3.UP)
		sleeve.transform = Transform3D(direction.scaled_local(Vector3(1,1,reach.length())),wrist)
