extends Node3D

const Kit := preload("res://game/world/mesh_kit.gd")
const PAINT := [Color("cc462b"),Color("168880"),Color("e8a222")]
var trim := StandardMaterial3D.new()
var rosa: Node3D
var pendant: Node3D
var swing_speed := Vector2.ZERO
var bulb: MeshInstance3D
var can: MeshInstance3D
var spring: MeshInstance3D
var game
var clock := 0.0


func _box(parent: Node3D, p: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	part.mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	part.material_override = mat
	parent.add_child(part)
	part.position = p
	return part


func _mark(text: String, p: Vector3, scale_px: float) -> Label3D:
	var label := Label3D.new()
	label.font_size = 64
	label.pixel_size = scale_px
	label.text = text
	label.render_priority = 12
	label.outline_render_priority = 11
	label.position = p
	label.rotation.y = -PI/2
	label.modulate = Color("fdf0cd")
	label.outline_size = 8
	add_child(label)
	return label


func setup(scene: Node) -> void:
	game = scene
	_fittings()
	_coachwork()
	var brass := Color("e9ad43")
	var iron := Color("362a31")
	for side in [-1,1]:
		for stripe in [0.0,0.13]:
			var band := _box(self,Vector3(side*1.31,1.86+stripe,2.17),Vector3(.025,.09 if stripe==0 else .035,8.7),brass)
			band.material_override = trim
		_box(self,Vector3(side*1.17,2.38,1.05),Vector3(.04,.07,6.5),brass).material_override = trim
	_box(self,Vector3(0,2.293,-4.09),Vector3(2.1,.065,.09),brass).material_override = trim
	# Stitched runner, with a matching enamel key fob under the visor.
	_box(self,Vector3(-.18,1.413,1.15),Vector3(.54,.014,4.92),brass).material_override = trim
	for i in 14:
		for side in [-1,1]:
			var stitch := _box(self,Vector3(-.18+side*.075,1.425,-1+i*.34),Vector3(.18,.01,.034),Color("f5d8a2"))
			stitch.rotation.y = side*.48
	game.pickers.hull_strike.connect(_brace)
	pendant = Node3D.new()
	add_child(pendant)
	pendant.position = Vector3(-.08,3.38,-4.02)
	_box(pendant,Vector3(0,-.13,0),Vector3(.006,.26,.006),iron)
	var fob := _box(pendant,Vector3(0,-.29,0),Vector3(.065,.065,.016),brass)
	fob.rotation.z = PI/4
	fob.material_override = trim
	_box(pendant,Vector3(0,-.29,.012),Vector3(.03,.03,.008),brass).rotation.z = PI/4
	can = _box(self,Vector3(.89,1.68,4.24),Vector3(.36,.54,.21),Color("a52e1f"))
	_box(can,Vector3(.09,.29,0),Vector3(.09,.055,.08),iron)
	_box(can,Vector3(-.04,.32,0),Vector3(.14,.045,.05),brass)
	# A field repair kit, enamel switch, two brass contacts and a return spring.
	_box(self,Vector3(.62,2.31,.36),Vector3(.49,.2,.34),Color("b03123"))
	_box(self,Vector3(.62,2.423,.36),Vector3(.5,.038,.35),iron)
	for z in [.26,.46]:
		_box(self,Vector3(.56,2.465,z),Vector3(.08,.065,.04),brass)
	bulb = _box(self,Vector3(.56,2.496,.36),Vector3(.055,.05,.18),Color("94feb7"))
	spring = _box(self,Vector3(.74,2.49,.36),Vector3(.045,.06,.23),Color("d2cfb9"))
	_mark("12 V    /    AUX",Vector3(.366,2.325,.36),.00074)
	# June's pencil ticks on the rear door jamb, in uneven increments.
	for i in 5:
		_box(self,Vector3(1.20,2.34+i*.106,4.14),Vector3(.04,.013,.14+i*.015),iron)
	_mark("KID   /   12",Vector3(1.16,2.86,4.14),.00072)
	rosa = _mark("FIND ROSA",Vector3(1.14,3.12,.38),.00105)
	rosa.visible = false
	_box(rosa,Vector3(0,.114,0),Vector3(.17,.14,.01),Color("f5e4ca"))
	_box(rosa,Vector3(0,.122,.01),Vector3(.143,.097,.01),Color("905446"))
	_box(rosa,Vector3(0,.127,.02),Vector3(.062,.074,.01),iron)
	_box(rosa,Vector3(.008,.118,.029),Vector3(.039,.048,.01),Color("f0ac82"))


func _brace(zone: String) -> void:
	var lateral := -1. if zone=="LEFT" else 1. if zone=="RIGHT" else 0.
	swing_speed += Vector2(lateral*3.2,2.8 if zone=="FRONT" else -2.8 if zone=="REAR" else .4)
	listening = 1.45
	startled_side = .01 if zone=="FRONT" else lateral
	game.dot_node.brace(lateral)
	for guest in [game.director._wren,game.director._wren_radio]:
		if guest.visible: guest.brace(lateral)


func _process(delta: float) -> void:
	clock += delta
	trim.albedo_color = PAINT[game.hud.menu.trim]
	var dt := minf(delta,.05)
	var angles := Vector2(pendant.rotation.z,pendant.rotation.x)
	var goal := Vector2(game.marge.body.rotation.z*3.,-game.marge.body.rotation.x*3.)
	swing_speed += ((goal-angles)*33.-swing_speed*2.6)*dt
	angles = (angles+swing_speed*dt).limit_length(.78)
	pendant.rotation.z = angles.x
	pendant.rotation.x = angles.y
	bulb.material_override.albedo_color = Color("ff532e") if game.director.fault else Color("94feb7")
	spring.visible = not game.gun.improved
	game.dot_node.rotation.y = sin(clock*1.5)*.05 + (.35 if game.hud.talking() and game.dot_node.passenger else 0.0)
	_dog(delta)


# The narrow path clears the bunks, ladder and folding seats.
const WALK_PATH := [Vector3(-.72,1.52,3.65),Vector3(-.08,1.4,3.65),Vector3(-.08,1.4,5.71),Vector3(.24,1.4,6.08)]
var waypoint := 0
var direction := 1
var rest := 18.
var stride := 0.
var dog_parts := {}
const Ground := preload("res://game/demo/ground.gd")
var outside := false
var trail: Array[Vector3] = []
var counter_side := 0.
var cabin_pose: Transform3D
var listening := 0.
var startled_side := 1.

func _dog(dt: float) -> void:
	var dog: Node3D = game.biscuit
	if dog_parts.is_empty():
		for piece in dog.find_children("*","MeshInstance3D",true,false):
			dog_parts[String(piece.name)] = piece
		# The eye and ear pivots were exported in dog space.
		for id in ["EyeL","EyeR","EarL","EarR"]:
			dog_parts[id].reparent(dog_parts.Snout,true)
	var d = game.director
	var visiting: bool = game.player.mode==game.player.Mode.WORLD and d.beat in ["wally_near","wally_done"] and d._flags.has("wally_stop")
	if game.night.night>.43 and game.player.mode==game.player.Mode.WORLD:
		listening = 1.
	elif not game.memories.below and (visiting or (game.marge.camping and game.player.mode==game.player.Mode.WORLD)):
		_follow(dt,dog)
		return
	if outside:
		dog.reparent(game.marge.body,false)
		dog.transform = cabin_pose
		dog_parts.Coat.position.y = .33
		dog.reset_physics_interpolation()
		trail.clear()
		counter_side = 0.
		outside = false
	listening = maxf(0.,listening-dt)
	var tense: bool = listening>0. or game.director.beat in ["chase","crossing"] or (game.night.night>.4 and not game.marge.lights_on)
	var pet: bool = game.crew.pet_time>0.
	var eye: Vector3 = game.marge.body.to_local(game.camera.global_position)
	var offset := eye-dog.position
	var close: bool = game.player.mode==2 and offset.length()<2.15
	if game.director.beat!="intro" and not pet and not tense: rest -= dt
	var nap := rest>3. and rest<12. and not (close or tense or pet)
	var walking := rest<=0. and not (close or tense or pet)
	var target := dog.rotation.y
	if is_instance_valid(game.home) and dog.get_parent()==game.home:
		var age:float = game.story_props.elapsed
		var travel := smoothstep(1.6,4.2,age)
		var awake := age>0.
		nap = not awake
		target = PI if travel>0. else -.11
		dog.position = Vector3(-2.31,.064,-5.46+travel*1.61)
		walking = travel>0. and travel<1.
		if walking: stride += dt*12.
		if age>1.44:
			var glove = game.story_props.glove
			glove.position = dog.position+Vector3(0,.28,.57)
			glove.rotation.x = -.68
			if age>4.3: glove.position.y = maxf(.078,.28-(age-4.3))
	elif walking:
		var goal: Vector3 = WALK_PATH[waypoint+direction]
		var step := goal-dog.position
		target = atan2(-step.x,-step.z)
		if absf(angle_difference(target,dog.rotation.y))<.37:
			dog.position = dog.position.move_toward(goal,dt*.84)
			stride += dt*12.
			if dog.position.is_equal_approx(goal):
				waypoint += direction
				if waypoint==0 or waypoint==WALK_PATH.size()-1:
					direction = -direction
					rest = 22. if waypoint==0 else 14.
	elif listening>0. and not pet:
		target = -startled_side*1.23 if startled_side!=0. else PI
	elif close or pet:
		target = atan2(-offset.x,-offset.z)
	elif waypoint==0:
		target = -1.5 if game.director._flags.has("rustle") else -.56
	else:
		target = .26
	dog.rotation.y = lerp_angle(dog.rotation.y,target,1.-exp(-dt*6.))
	# Rise from a nap with the front paws stretched out, then settle.
	var stretch := sin(PI*clampf((3.-rest)/2.45,0.,1.)) if not (close or pet or tense) else 0.
	var gait := sin(stride)*.5 if walking else 0.
	for part in ["Front","LeftHind","RightHind"]:
		var leg := dog_parts[part] as Node3D
		leg.rotation.x = lerpf(leg.rotation.x,-gait if part=="RightHind" else gait+.48*stretch if part=="Front" else gait,1.-exp(-dt*23.))
	var snout := dog_parts["Snout"] as Node3D
	snout.rotation.x = lerpf(snout.rotation.x,-.8 if nap else -.52*stretch if stretch>.02 else .24+.074*sin(game.crew.pet_time*8.) if pet else .24 if tense else .055*sin(clock*2.3),1.-exp(-dt*4.))
	snout.rotation.z = .14*sin(game.crew.pet_time*6.) if pet else .14*sin(clock*2.) if close else 0.
	_expression(nap,pet,tense)
	var tail := dog_parts["Tail"] as Node3D
	tail.rotation.y = sin(clock*(13. if pet else 7.))*(.78 if pet else .015 if tense else .42 if walking or close else .06)
	tail.rotation.x = -.55 if tense else .63 if nap else 0.
	dog_parts["Coat"].scale.y = 1.+.026*sin(clock*(6. if tense else 2.2))
	for it in game.player.interactables:
		if it.id=="pet":
			it.pos = dog.position+Vector3.UP*.43
			break


func _expression(asleep: bool,pet: bool,alert: bool) -> void:
	var blink := clampf(absf(fmod(clock,3.83)-2.2)*14.,.06,1.)
	for s: float in [-1.,1.]:
		var eye: Node3D = dog_parts.EyeL if s>0 else dog_parts.EyeR
		eye.scale.y = .055 if asleep else blink*(.24 if pet else 1.)
		var ear: Node3D = dog_parts.EarL if s>0 else dog_parts.EarR
		ear.rotation.z = s*(.24 if alert else -.24 if asleep else .06*sin(clock*4.+s))
		ear.rotation.x = .24*sin(clock*11.+s) if pet else .11*sin(clock*2.+s)


func _on_ground(p: Vector3) -> Vector3:
	p.y = Ground.height(p.x,p.z)+.012
	return p


func _follow(dt: float,dog: Node3D) -> void:
	var feet := _on_ground(game.player.global_position)
	if not outside:
		outside = true
		cabin_pose = dog.transform
		dog.reparent(game,true)
		dog.global_position = _on_ground(game.marge.model.to_global(Vector3(-.36,0,7.65)))
		dog.reset_physics_interpolation()
		trail.append(feet)
	# Follow the player's footsteps through the gap between the two vehicles.
	if feet.distance_to(trail.back())>.19:
		trail.append(feet)
	var seller: Node3D = game.director._van.get_node("Wally")
	var near := feet.distance_to(seller.global_position)<3.6
	var van: Node3D = game.director._van
	var local := van.to_local(feet)
	var at_counter := near and local.x>1.48 and (counter_side!=0. or dog.global_position.distance_to(feet)<2.2) and van.to_local(dog.global_position).x>1.48
	if at_counter and counter_side==0.:
		counter_side = 1. if local.z<seller.position.z else -1.
	if not near: counter_side = 0.
	var goal: Vector3 = trail.front()
	var offset := goal-dog.global_position
	offset.y = 0.
	var walking := trail.size()>1 and (trail.size()>6 or dog.global_position.distance_to(feet)>1.55)
	if at_counter:
		var spot := _on_ground(van.to_global(seller.position+Vector3(.8,0,.73*counter_side)))
		offset = spot-dog.global_position
		walking = offset.length()>.05
		if walking:
			var distance := minf(offset.length(),dt*2.7)
			dog.global_position = _on_ground(dog.global_position.move_toward(spot,distance))
			stride += distance*6.
		else:
			offset = seller.global_position-dog.global_position
		trail.assign([feet])
	elif walking:
		var budget := dt*(6.2 if trail.size()>12 else 3.2)
		while budget>0. and trail.size()>1:
			offset = trail.front()-dog.global_position
			offset.y = 0.
			var distance := minf(offset.length(),budget)
			stride += distance*6.
			dog.global_position = _on_ground(dog.global_position+offset.normalized()*distance)
			budget -= distance
			if offset.length()<=distance+.001: trail.pop_front()
			else: break
	else:
		offset = (seller.global_position if near else feet)-dog.global_position
	if offset.length_squared()>.0001:
		dog.rotation.y = lerp_angle(dog.rotation.y,atan2(-offset.x,-offset.z),1.-exp(-dt*12.))
	var step := sin(stride) if walking else 0.
	dog_parts.Front.rotation.x = step*.57
	dog_parts.LeftHind.rotation.x = -.42*step
	dog_parts.RightHind.rotation.x = .42*step
	dog_parts.Coat.position.y = .33+absf(step)*.033
	dog_parts.Snout.rotation.x = .1+.09*step if walking else .38+.055*sin(clock*3.)
	dog_parts.Snout.rotation.z = .16*sin(clock*2.8) if near else .055*step
	dog_parts.Tail.rotation = Vector3(-.12,sin(clock*(14. if near else 10.))*.85,0.)
	_expression(false,false,near)


# Painted enamel plates, mounted on the actual fittings.
func _plate(title: String, at: Vector3, yaw: float, size: float, colour: Color) -> void:
	var mount := Node3D.new()
	add_child(mount)
	mount.position = at
	mount.rotation.y = yaw
	var h := size*.29
	_box(mount,Vector3.ZERO,Vector3(size,h,.024),Color("211d25"))
	_box(mount,Vector3(0,0,.014),Vector3(size*.965,h*.86,.01),colour)
	var letters := Label3D.new()
	letters.text = title
	letters.render_priority = 12
	letters.outline_render_priority = 11
	letters.font = preload("res://assets/fonts/bowlby_one_sc/BowlbyOneSC-Regular.ttf")
	letters.font_size = 76
	letters.outline_size = 2
	letters.pixel_size = size*.83/maxf(letters.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,76).x,400)
	letters.position.z = .024
	letters.modulate = Color("fff3cc")
	mount.add_child(letters)
	for x in [-.455,.455]:
		_box(mount,Vector3(x*size,0,.025),Vector3(.016,.016,.008),Color("e4c576"))


func _fittings() -> void:
	var green := Color("11534d")
	var red := Color("9e3022")
	var navy := Color("213a5a")
	var gold := Color("ffb51f")
	_plate("PATCHES",Vector3(-.598,1.655,5.37),PI*.5,.365,red)
	_plate("FM",Vector3(.756,2.736,5.26),-PI*.5,.27,navy)
	_plate("EXIT", Vector3(-.05,3.55,6.47),PI,.78,green)
	_plate("ROOF",Vector3(-.75,3.46,.32),PI,.54,navy)
	_plate("ROOF",Vector3(-.75,3.46,.45),0,.54,navy)
	# Close the two ends of the lower bunk. The aisle curtain can still slide.
	for end_z in [2.78,4.71]:
		_box(self,Vector3(.84,2.39,end_z),Vector3(.84,1.18,.055),Color("462e24"))
		for i in 6:
			var timber := Color("875a3b") if i%2 else Color("976843")
			_box(self,Vector3(.84,1.91+i*.19,end_z-.034),Vector3(.806,.182,.03),timber)
		for x in [.492,1.18]:
			_box(self,Vector3(x,2.39,end_z-.059),Vector3(.043,1.14,.022),navy)
			for y in [1.93,2.39,2.85]:
				_box(self,Vector3(x,y,end_z-.076),Vector3(.026,.026,.014),gold)
	# Canvas shade on the window behind the sleeper.
	_box(self,Vector3(1.218,2.47,3.74),Vector3(.038,1.01,1.92),Color("69523c"))
	for y in [2.04,2.86]:
		_box(self,Vector3(1.19,y,3.74),Vector3(.022,.045,1.89),Color("47342e"))
	_plate("BUNKS",Vector3(.76,3.01,2.69),PI,.63,navy)
	_plate("FUSES",Vector3(.60,2.33,.174),PI,.43,red)
	_plate("RADIO",Vector3(-.84,3.16,-2.06),0,.63,green)
	_plate("CAB",Vector3(-.06,3.56,-2.48),0,.74,green)
	_plate("REPAIRS",Vector3(1.15,2.52,.02),-PI/2,.81,red)
	# The grab points share one safety colour even in the blue of Frostwood.
	for x in [-.95,-.55]:
		for y in [2.06,2.83,3.78]:
			_box(self,Vector3(x,y,.38),Vector3(.066,.38,.066),gold)
	for k in 7:
		_box(self,Vector3(-.75,1.70+k*.37,.38),Vector3(.36,.042,.055),gold)
	_box(self,Vector3(.276,2.48,6.53),Vector3(.055,.39,.065),gold)
	# Red toolbox has a grip, hinges and a fuse diagram on the cover.
	for x in [.45,.79]:
		_box(self,Vector3(x,2.485,.50),Vector3(.035,.12,.035),gold)
	_box(self,Vector3(.62,2.554,.5),Vector3(.37,.032,.035),gold)
	for x in [.46,.76]:
		_box(self,Vector3(x,2.39,.18),Vector3(.05,.06,.024),Color("e7d3ac"))



func _coachwork() -> void:
	var st := Kit.begin()
	var oak := Color("76422e")
	var leather := Color("a05932")
	var iron := Color("303640")
	var brass := Color("e9ae4a")
	var enamel := Color("175951")
	# Curved roof bows, with gussets and brass fasteners at the change of angle.
	for z in [-1.61,1.29,2.66,4.38]:
		for side in [-1.0,1.0]:
			var s := float(side)
			var a := Vector3(1.19*s,3.14,z)
			var b := Vector3(1.16*s,3.53,z)
			var c := Vector3(.88*s,3.84,z)
			var d := Vector3(0,3.94,z)
			Kit.beam(st,a,b,.112,oak)
			Kit.beam(st,b,c,.12,oak)
			Kit.beam(st,c,d,.105,oak)
			Kit.beam(st,b.lerp(c,.16),b.lerp(c,.66),.132,iron)
			Kit.limb(st,b.lerp(c,.4)+Vector3.FORWARD*.085,b.lerp(c,.4)+Vector3.BACK*.085,.033,.033,8,brass)
	# Open socket case, pin wrench, copper coils and a vice with a screw handle.
	for i in 6:
		var p := Vector3(.9,2.22,.48-i*.092)
		Kit.limb(st,p,p+Vector3.UP*(.15+.025*i),.038,.038,8,iron)
		Kit.limb(st,p+Vector3.UP*.1,p+Vector3.UP*.135,.04,.04,8,brass)
	var foot := Vector3(.49,2.21,-.41)
	Kit.limb(st,foot,foot+Vector3.UP*.14,.154,.085,10,enamel)
	for z in [-.07,.07]:
		var p := foot+Vector3(0,.18,z)
		Kit.box(st,Transform3D(Basis(),p),Vector3(.21,.15,.075),enamel)
		Kit.box(st,Transform3D(Basis(),p+Vector3.UP*.08),Vector3(.23,.04,.09),iron)
	Kit.limb(st,foot+Vector3(0,.14,-.26),foot+Vector3(0,.14,.13),.022,.022,10,brass)
	Kit.limb(st,foot+Vector3(-.11,.06,-.24),foot+Vector3(.11,.22,-.24),.018,.018,8,iron)
	# The radio is an old round speaker horn with a fan grille.
	var horn := Vector3(-.8,3.47,-2.13)
	Kit.limb(st,horn-Vector3.UP*.48,horn,.064,.045,8,iron)
	Kit.limb(st,horn,horn+Vector3.BACK*.24,.06,.215,14,brass)
	Kit.limb(st,horn+Vector3.BACK*.24,horn+Vector3.BACK*.257,.185,.185,14,iron)
	for i in 7:
		var dir := Vector3.RIGHT.rotated(Vector3.BACK,i*PI/7.0)
		Kit.beam(st,horn+Vector3.BACK*.26-dir*.17,horn+Vector3.BACK*.26+dir*.17,.012,leather)
	# A vertical grab loop and offset stove chimney distinguish the galley.
	var elbow := Vector3(-1.08,3.64,1.96)
	Kit.limb(st,elbow,Vector3(-1.08,2.41,1.96),.078,.085,10,iron)
	Kit.limb(st,elbow,Vector3(-1.23,3.78,1.96),.078,.08,10,iron)
	for y in [2.44,2.76,3.42]:
		Kit.limb(st,Vector3(-1.08,y,1.96),Vector3(-1.08,y+.053,1.96),.096,.096,10,brass)
	var fittings := MeshInstance3D.new()
	fittings.mesh = Kit.finish(st)
	add_child(fittings)
