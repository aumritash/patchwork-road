extends Node3D
## The departure bay on the Car Deck. Built only for a new journey.
const Kit := preload("res://game/world/mesh_kit.gd")
const Cab := preload("res://game/vehicle/cockpit.gd")
var game
var m
var p
var stage := 0
var gate := Node3D.new()
var canvas: Array[Node3D] = []
var lamp: OmniLight3D
var rain := AudioStreamPlayer3D.new()
var deck := StaticBody3D.new()
var clock := 0.
var departing := false
var original: Array = []
var quilt:MeshInstance3D
var notice: Label3D
var roll := 0.
var saved_dog := Transform3D.IDENTITY
var lanyard := Node3D.new()
var title_time := 0.
var lights: Array[OmniLight3D] = []

func _box(st: SurfaceTool,at: Vector3,size: Vector3,hex: String) -> void:
	Kit.box(st,Transform3D(Basis(),at),size,Color(hex))

func _solid(at: Vector3,size: Vector3) -> void:
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	col.position = at
	deck.add_child(col)

func _sign(parent: Node3D,words: String,at: Vector3,h: float,back := false) -> Label3D:
	var sign := Cab.legend(parent,words,at,h,Color("ffe2a1"))
	sign.rotation.y = PI if back else 0.
	sign.no_depth_test = false
	return sign

func _glow(at: Vector3,size: float,tint: Color,strength: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	add_child(light)
	light.position = at
	light.omni_range = size
	light.light_color = tint
	light.light_energy = strength
	lights.append(light)
	return light

func _init() -> void:
	add_child(deck)
	add_child(gate)
	add_child(lanyard)
	add_child(rain)

func _shell() -> void:
	var st := Kit.begin()
	var lit := Kit.begin()
	_box(st,Vector3(0,-.065,1),Vector3(13.,.2,23.),"59524a")
	_solid(Vector3(0,-.065,1),Vector3(13.,.2,23.))
	_box(st,Vector3(0,7.83,1),Vector3(13.4,.22,23.4),"2e3538")
	_box(st,Vector3(0,3.8,12.38),Vector3(13.,8.,.24),"295054")
	_solid(Vector3(0,3.8,12.38),Vector3(13.,8.,.24))
	for s in [-1.,1.]:
		_box(st,Vector3(6.41*s,3.8,1),Vector3(.24,8.,23.),"3e5151")
		_solid(Vector3(6.41*s,3.8,1),Vector3(.24,8.,23.))
		_box(st,Vector3(6.25*s,.74,1),Vector3(.1,1.46,23.),"823f2b")
		_box(st,Vector3(6.19*s,1.48,1),Vector3(.08,.083,23.),"dda24d")
		_box(st,Vector3(s*5.28,3.85,-10.34),Vector3(2.45,8.,.3),"30414a")
		_solid(Vector3(s*5.28,3.85,-10.34),Vector3(2.45,8.,.3))
		_box(st,Vector3(s*2.11,.043,1),Vector3(.1,.009,22.),"d29742")
		for i in 8:
			var z := -9.5+i*3.
			_box(st,Vector3(6.03*s,3.83,z),Vector3(.29,7.77,.22),"233339")
			Kit.beam(st,Vector3(6.*s,5.5,z),Vector3(3.84*s,7.58,z),.21,Color("80513b"))
			_box(st,Vector3(3.1*s,7.55,z),Vector3(6.2,.27,.22),"6b3f32")
			_box(st,Vector3(6.24*s,4.6,z+1.41),Vector3(.06,1.54,2.41),"1f2a35")
			for j in 4:
				_box(lit,Vector3(6.19*s,4.6,z+.57+j*.56),Vector3(.04,1.35,.48),"819e9d" if j!=i%4 else "577574")
			_box(st,Vector3(6.1*s,4.6,z+1.41),Vector3(.18,.09,2.4),"283735")
			if i%2==1:
				Kit.beam(st,Vector3(3.*s,7.5,z),Vector3(3.*s,5.92,z),.033,Cab.INK)
				Kit.limb(st,Vector3(3.*s,5.92,z),Vector3(3.*s,5.64,z),.105,.48,12,Color("a85236"))
				Kit.limb(lit,Vector3(3.*s,5.64,z),Vector3(3.*s,5.6,z),.39,.37,12,Color("ffe0a0"))
		for i in 45:
			_box(st,Vector3(2.38*s,.043,-10.+i*.5),Vector3(.24,.01,.092),"ce9d57")
	for j in 3:
		Kit.limb(st,Vector3(-5.62+j*.245,6.84,-10.),Vector3(-5.62+j*.245,6.84,12.),.092,.092,9,Color("ab6b3e"))
	for j in 29:
		_box(st,Vector3(0,.04,-10.26+j*.8),Vector3(12.5,.004,.022),"2d3033")
	_box(st,Vector3(0,6.98,-10.25),Vector3(8.25,1.59,.26),"21393c")
	_sign(self,"PORT  NOWHERE     /     CAR  DECK",Vector3(0,6.99,-10.09),.31)
	_sign(self,"JUNE’S    •    REPAIRS",Vector3(0,5.82,12.24),.51,true)
	_sign(self,"BAY   07",Vector3(-4.7,2.8,12.24),.33,true)
	Cab.mesh(self,"Ship ribs",st)
	Cab.mesh(self,"Salt glass",lit,true)
	st = Kit.begin()
	for i in 25:
		_box(st,Vector3(0,.13+i*.253,-10.27),Vector3(8.22,.253,.16),"614136" if i%2 else "795144")
		_box(st,Vector3(0,.22+i*.253,-10.16),Vector3(8.22,.023,.038),"372929")
	_box(st,Vector3(0,2.92,-10.12),Vector3(6.6,1.33,.09),"263739")
	_sign(gate,"ROUTE    09",Vector3(0,2.98,-10.05),.56)
	Cab.mesh(gate,"Rolling door",st)
	_glow(Vector3(1,5.1,-6.7),8.,Color("ffcc87"),2.4)
	_glow(Vector3(-3.,4.7,6.),7.5,Color("ffc47a"),2.1)
	_glow(Vector3(4.4,3.9,1.),6.,Color("93c3d3"),1.9)
	lamp = _glow(Vector3(-3.89,2.45,-6.74),3.45,Color("ffba62"),2.6)

func _bench() -> void:
	var st := Kit.begin()
	_box(st,Vector3(-4.2,.52,-5.99),Vector3(3.32,1.04,.91),"256060")
	_solid(Vector3(-4.2,.56,-5.99),Vector3(3.32,1.12,.91))
	_box(st,Vector3(-4.2,1.08,-5.99),Vector3(3.53,.114,1.01),"9f643a")
	for i in 7:
		_box(st,Vector3(-4.26,.176+.131*i,-6.46),Vector3(1.86,.119,.042),"294347")
		_box(st,Vector3(-4.26,.176+.131*i,-6.5),Vector3(.46,.033,.045),"bc925e")
	_box(st,Vector3(-4.56,1.79,-5.58),Vector3(2.4,1.4,.12),"503629")
	for i in 6:
		var at := Vector3(-5.5+i*.157,2.17,-5.689)
		Kit.limb(st,at,at-Vector3.UP*(.53-.054*i),.017,.024,7,Color("b3ab88"))
		Kit.limb(st,at,at+Vector3.FORWARD*.031,.055,.055,8,Color("aaa186"))
		Kit.limb(st,at+Vector3.FORWARD*.032,at+Vector3.FORWARD*.036,.027,.027,7,Cab.INK)
	_box(st,Vector3(-3.97,1.78,-5.67),Vector3(.91,1.04,.021),"f0cf90")
	_box(st,Vector3(-3.97,2.28,-5.704),Vector3(.29,.056,.024),"bd924b")
	notice = _sign(self,"KID,\n\nShe’s yours.\nKeep her\nmoving.\n\n— J.",Vector3(-3.97,1.79,-5.692),.067,true)
	notice.modulate = Color("492a21")
	for j in 3:
		var a := Vector3(-3.18+j*.183,1.145,-5.86)
		Kit.limb(st,a,a+Vector3.UP*.26,.078,.083,12,Color("aa462b") if j!=1 else Color("326168"))
		Kit.limb(st,a+Vector3.UP*.26,a+Vector3.UP*.291,.071,.068,12,Cab.BONE)
	var key := Kit.begin()
	var ring := Vector3(-4.16,1.17,-6.22)
	for i in 14:
		var a := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/14.)*.074
		Kit.limb(key,ring+a,ring+a.rotated(Vector3.UP,TAU/14.),.012,.012,6,Cab.BONE)
	_box(key,ring+Vector3(.165,0,0),Vector3(.22,.022,.042),"ffc252")
	for x in [.208,.25]: _box(key,ring+Vector3(x,0,.031),Vector3(.023,.021,.043),"e3a941")
	Cab.mesh(self,"Keys",key)
	for j in 4:
		Kit.limb(st,Vector3(4.62,.07+.36*j,7.),Vector3(4.62,.39+.36*j,7.),.78,.78,16,Color("241f20"))
	for j in 3:
		_box(st,Vector3(5.27,.55+j*1.1,-3.2),Vector3(1.42,1.07,1.44),"84492f")
		for k in [-1,1]:
			_box(st,Vector3(5.27+.49*k,.55+j*1.1,-3.2),Vector3(.08,1.09,1.48),"382d2a")
	_solid(Vector3(5.27,1.6,-3.2),Vector3(1.45,3.2,1.46))
	_solid(Vector3(4.62,.73,7.),Vector3(1.52,1.46,1.52))
	Cab.mesh(self,"June’s workbench",st)

func _tarp() -> void:
	var st := Kit.begin()
	for j in 16:
		var x := -1.91+j*.24
		var y := 5.61-.19*absf(x)+.065*cos(j*2.8)
		Kit.quad(st,Vector3(x,y,-5.86),Vector3(x+.242,5.61-.19*absf(x+.24)+.065*cos((j+1)*2.8),-5.86),Vector3(x+.242,5.59,8.13),Vector3(x,5.59,8.13),Color("6a826c"),Vector3.UP)
	canvas.append(Cab.mesh(self,"Tarpaulin",st))
	for side in [-1.,1.]:
		st = Kit.begin()
		for j in 34:
			var z := -5.87+j*.414
			var a := Vector3(side*(1.913+.086*sin(j*2.26)),.56+.13*cos(j*1.21),z)
			var b := Vector3(side*(1.913+.086*sin((j+1)*2.26)),.56+.13*cos((j+1)*1.21),z+.415)
			var top := Vector3(side*1.91,5.24,z)
			Kit.quad(st,a,b,top+Vector3.BACK*.415,top,Color("48645b") if j%2 else Color("58715f"),Vector3.RIGHT*side)
			Kit.beam(st,a,b,.033,Color("caa772"))
		canvas.append(Cab.mesh(self,"Side canvas",st))
	for end in [-5.89,8.17]:
		st = Kit.begin()
		for i in 16:
			var x := -1.92+i*.24
			var a := Vector3(x,.55+.096*cos(i),end+.063*sin(i*2.))
			var b := Vector3(x+.241,.55+.096*cos(i+1),end+.063*sin((i+1)*2.))
			Kit.quad(st,a,b,Vector3(b.x,5.62-.19*absf(b.x),end),Vector3(a.x,5.62-.19*absf(a.x),end),Color("4b6a61") if i%2 else Color("587264"),Vector3.BACK*signf(end))
			Kit.beam(st,a,b,.028,Color("cfab75"))
		canvas.append(Cab.mesh(self,"End canvas",st))
	st = Kit.begin()
	Kit.beam(st,Vector3(-1.56,4.96,-6.),Vector3(-1.56,1.56,-6.),.026,Cab.BONE)
	_box(st,Vector3(-1.56,1.45,-6.08),Vector3(.69,.36,.105),"ba4522")
	_sign(lanyard,"PULL",Vector3(-1.56,1.45,-6.15),.12,true)
	Cab.mesh(lanyard,"Release",st)

func _target(id: String,pos: Vector3,text: String,reach := 2.8) -> void:
	p.interactables.append({"id":id,"frame":"world","modes":["WORLD"],"pos":to_global(pos),"prompt":text,"reach":reach,"radius":.91})

func begin(scene) -> void:
	game = scene
	m = scene.marge
	p = scene.player
	position = m.position
	rotation.y = m.yaw
	_shell()
	_bench()
	game.story_props.garage(self)
	_tarp()
	original = p.interactables.duplicate()
	p.interactables.clear()
	p.interacted.connect(_use)
	preload("res://game/demo/berth.gd").build(self)
	_target("keyring",Vector3(-3.97,1.66,-5.82),"Read June’s note and take the keys",3.3)
	_target("canvas",Vector3(-1.56,1.45,-6.1),"Pull off the canvas")
	m.driver = "none"
	p.mode = p.Mode.WORLD
	p._place(to_global(Vector3(-4.02,.17,-8.74)))
	p.yaw = rotation.y+PI
	p.pitch = -.14
	p.frozen = false
	saved_dog = game.biscuit.transform
	game.biscuit.reparent(self,false)
	game.biscuit.position = Vector3(-2.31,.064,-5.46)
	game.biscuit.rotation.y = PI
	game.dot_node.hide()
	game._show_crew()
	game.hud.black()
	game.hud.fade(0.,1.28)
	game.hud.objective("Port Nowhere   /   Home   ·   Read June’s note")
	game.hud.hint("WASD to walk   /   Look at the note and press E" if not game.hud.pad else "Left stick to walk   /   Look at the note and press X",6.)
	if not game.sound.silent:
		rain.position = Vector3(0,6.,-3.)
		rain.stream = _rain()
		rain.volume_db = -14.
		rain.unit_size = 9.
		rain.play()
	game.sound.cue("static")

func _rain() -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.mix_rate = 16000
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	data.resize(96000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 332
	var roof := 0.
	var drip := 0.
	var phase := 0.
	var freq := 0.
	for i in 48000:
		if rng.randf()<.0026:
			drip = rng.randf_range(.13,.47)
			freq = rng.randf_range(.27,1.62)
		phase += freq
		drip *= .985
		roof = .71*roof+.29*rng.randf_range(-.29,.29)
		data.encode_s16(2*i,int(31800.*(roof+drip*sin(phase))*smoothstep(0.,300.,minf(i,48000-i))))
	clip.data = data
	clip.loop_end = 48000
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return clip

func _use(id: String) -> void:
	match id:
		"quilt":
			if stage>=4 or game.director.facts.has("quilt"): return
			game.director._remove("quilt")
			game.director.facts.quilt = true
			quilt.hide()
			if stage==1: game.hud.objective("Pull the red tab on the canvas")
			game.story_props.restore()
			game.sound._motif("HOME")
			game.hud.hint("June used to tuck the frayed edge against the wall.",4.)
		"keyring":
			if stage!=0: return
			stage = 1
			game.director.facts.keys = true
			get_node("Keys").hide()
			game.director._remove(id)
			game.sound.cue("bolt")
			game.hud.hint("“She’s yours. Keep her moving.”   — June",5.)
			await game.story_props.choose(self)
		"canvas":
			if stage==0:
				game.hud.hint("The keys are on the workbench beside June’s note.")
				return
			if stage!=1 or game.hud.asking(): return
			stage = 2
			lanyard.hide()
			game.director._remove(id)
			game.sound.attached(self,Vector3(-1.5,2.,-5.8),"scritch",-9.,.46)
			game.hud.objective("Marge   /   Follow the yellow line past Biscuit")
		"board_cab":
			if stage!=3: return
			stage = 4
			p.frozen = true
			game.hud.fade(1.,.31)
			game.sound.cue("air")
			await get_tree().create_timer(.36,false).timeout
			_enter()
			game.hud.fade(0.,.54)
			game.hud.hint("",0.)
			game.hud.objective("June left you a tape")
			game.director.ignition = "tape"
			p.conversation_frame = m.body
			p.blend = 1.
			var eye := Vector3(.119,2.678,-4.194)
			p.closeup = Transform3D(Basis.looking_at(Vector3(.105,2.31,-4.27)-eye),eye)

func _enter() -> void:
	if game.biscuit.get_parent()==self:
		game.biscuit.reparent(m.body,false)
		game.biscuit.transform = saved_dog
		game.biscuit.reset_physics_interpolation()
	p.interactables.assign(original)
	p.sit()
	m.driver = "none"
	game.dot_node.show()
	game._show_crew()
	stage = 5
	game.sound.cue("step")

func _physics_process(dt: float) -> void:
	if not game: return
	clock += dt
	if stage<4:
		var local: Vector3 = to_local(p.global_position)
		if absf(local.x)<1.58 and local.z> -6.05 and local.z<7.9:
			if local.z< -5.85: local.z = -6.05
			elif local.z>7.7: local.z = 7.9
			else: local.x = 1.58*signf(local.x)
			p.global_position = to_global(local)
		if local.z< -9.84 or local.z>11.9 or absf(local.x)>5.94:
			local.z = clampf(local.z,-9.84,11.9)
			local.x = clampf(local.x,-5.94,5.94)
			p.global_position = to_global(local)
		lamp.light_energy = 2.55+.04*sin(clock*13.)
		if stage<2: game.keepsakes.rest = 8.
	if stage==2:
		roll = minf(1.,roll+dt*.43)
		var fold := smoothstep(0.,.62,roll)
		var pull := smoothstep(.54,1.,roll)
		for i in canvas.size():
			var sheet := canvas[i]
			if i>0:
				sheet.scale.y = 1.-.987*fold
				sheet.position.y = 5.32-sheet.scale.y*5.32
			sheet.scale.z = 1.-.985*pull
			sheet.position.z = pull*8.12
			sheet.position.y += .14*sin(pull*PI) if i>0 else 0.
		if roll>=1.:
			for sheet in canvas: sheet.hide()
			stage = 3
			_target("board_cab",Vector3(-1.53,1.94,-3.69),"Climb into Marge",3.44)
			game.sound.cue("ratchet")
			game.keepsakes.listening = 4.
			game.hud.objective("Climb in   /   Driver’s door beside the yellow line")
	if stage==5:
		if game.director.ignition=="key" or game.director.beat=="route":
			if not departing:
				departing = true
				game.sound.attached(self,Vector3(0,3.,-10.),"ratchet",-8.,.53)
			gate.position.y = minf(6.49,gate.position.y+dt*4.65)
			if rain.playing: rain.volume_db = maxf(-60.,rain.volume_db-dt*14.)
			if game.director.beat=="route":
				var truck: Vector3 = to_local(m.position)
				if truck.z> -18. and absf(truck.x)>2.01:
					truck.x = clampf(truck.x,-2.01,2.01)
					m.position = to_global(truck)
				if truck.z>2.:
					truck.z = 2.
					m.position = to_global(truck)
					m.speed = maxf(0.,m.speed)
				if truck.z< -18.:
					stage = 6
					game.sound._motif("DEPART")
					game.hud.card("PATCHWORK ROAD","Route Nine     /     The fortieth summer")
					title_time = 2.05
	if stage==6:
		if title_time>0.:
			title_time -= dt
			if title_time<=0.: game.hud.card("","")
		if m.position.z<position.z-240.: queue_free()
