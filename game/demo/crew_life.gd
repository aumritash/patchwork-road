extends Node
## Optional, per-journey crew interactions. Captions use the normal skip and replay controls.
var game
var facts: Dictionary
var heard_below := false
var knock_delay := -1.
var galley := preload("res://game/demo/galley.gd").new()
var mugs: Node3D
var meal: Node3D
var badges: Array[Node3D] = []
const PET_LENGTH := 2.55
var pet_time := 0.
var pet_hand := Node3D.new()
var fingertips: Array[Node3D] = []
var pet_eye := Vector3.ZERO
var chat := 0
var last_chat := -1
var radio_index := 0
var last_ping := 0.
var scan_wait := 0.
const Kit := preload("res://game/world/mesh_kit.gd")
const CHAT := [
	["I used to sleep through the engine. Then June fixed the rattle. Didn't sleep for a week.", "You hear that little tick? I put it back."],
	["That dog saved my life once. Bit through a live wire.", "Mind you, he was the one who started the fire."],
	["If we ever find a lake, I'm taking a whole day off.", "You can wash the truck. I'll be in the water."],
]


func _target(id: String, pos: Vector3, prompt: String, reach := 1.9) -> void:
	game.player.interactables.append({"id":id,"frame":"rig","pos":pos,"radius":.5,"prompt":prompt,"reach":reach,"modes":["RIG"]})


func _mesh(st: SurfaceTool, parent: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = Kit.finish(st)
	parent.add_child(n)
	return n


func setup(scene: Node) -> void:
	game = scene
	facts = game.director.facts
	var cabin: Node3D = game.marge.body
	_make_glove(cabin)
	_target("coffee",Vector3(-.93,2.51,1.),"Brew coffee for the crew")
	_target("share",Vector3(-.94,2.43,2.24),"Share a meal")
	_target("pet",Vector3(-.72,1.95,3.65),"Pet Biscuit",2.16)
	_target("chat",Vector3(.62,2.64,-2.64),"Talk to Dot",2.3)
	_target("scan",Vector3(.77,2.63,5.27),"Scan the shortwave")
	_target("patch",Vector3(-.69,1.73,5.38),"Patch the hull",2.17)
	game.player.interactables.append({"id":"supply","frame":"world","pos":game.spur.camp.to_global(Vector3(0,1.43,.39)),"radius":.8,"prompt":"Salvage the relay kit","reach":2.3,"modes":["WORLD"]})
	var st := Kit.begin()
	for i in 2:
		var base := Vector3(-.76,2.36,1.64+i*.19)
		Kit.limb(st,base,base+Vector3.UP*.128,.061,.068,14,Color("ffefc1") if i==0 else Color("268782"))
		Kit.limb(st,base+Vector3.UP*.128,base+Vector3.UP*.131,.06,.06,14,Color("42271c"))
		for y in [.032,.105]:
			Kit.beam(st,base+Vector3(.05,y,0),base+Vector3(.103,y,0),.013,Color("d4c295"))
		Kit.beam(st,base+Vector3(.103,.032,0),base+Vector3(.103,.105,0),.013,Color("d4c295"))
	mugs = _mesh(st,cabin)
	mugs.hide()
	cabin.add_child(galley)
	galley.setup(self)
	st = Kit.begin()
	Kit.limb(st,Vector3(-.89,2.356,2.22),Vector3(-.89,2.39,2.22),.144,.179,16,Color("ebd3a2"))
	for i in 4:
		Kit.box(st,Transform3D(Basis(Vector3.UP,i*.15),Vector3(-.91,2.409+i*.031,2.22)),Vector3(.18,.028,.113),Color("dea354"))
	meal = _mesh(st,cabin)
	# Salvaged shortwave and a row of souvenir mounts above the port bench.
	st = Kit.begin()
	Kit.box(st,Transform3D(Basis(),Vector3(.99,2.57,5.27)),Vector3(.38,.33,.57),Color("453739"))
	Kit.box(st,Transform3D(Basis(),Vector3(.79,2.61,5.28)),Vector3(.03,.085,.43),Color("eca94b"))
	for i in 3:
		Kit.limb(st,Vector3(.79,2.48,5.11+i*.16),Vector3(.731,2.48,5.11+i*.16),.043,.043,9,Color("222225"))
	Kit.box(st,Transform3D(Basis(),Vector3(-.94,3.533,5.76)),Vector3(.142,.246,1.48),Color("553e32"))
	_mesh(st,cabin)
	for i in 3:
		st = Kit.begin()
		var p := Vector3(-.856,3.54,5.3+i*.46)
		Kit.limb(st,p,p+Vector3.RIGHT*.023,.109,.109,8,Color("d39d42"))
		Kit.limb(st,p+Vector3.RIGHT*.024,p+Vector3.RIGHT*.036,.084,.084,8,[Color("237774"),Color("9d372b"),Color("547fac")][i])
		var badge := _mesh(st,cabin)
		badge.hide()
		badges.append(badge)
		var tag := Label3D.new()
		tag.text = ["FM","09","✳"][i]
		tag.position = p+Vector3.RIGHT*.039
		tag.rotation.y = PI*.5
		tag.font_size = 64
		tag.pixel_size = .00132
		tag.render_priority = 12
		badge.add_child(tag)
	for i in 2:
		var socket := Marker3D.new()
		socket.name = "CrewSeat%d" % (i+1)
		socket.position = Vector3(-.89,1.95,5.34+.86*i)
		socket.rotation.y = -PI*.5
		cabin.add_child(socket)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0,3.72,5.67)
	lamp.omni_range = 2.62
	lamp.light_color = Color("ffc68a")
	lamp.light_energy = .87
	cabin.add_child(lamp)
	game.player.interacted.connect(_interact)
	_domestic_setup(cabin)
	game.marge.crashed.connect(func(speed):
		if speed>4.: facts.bumps = int(facts.get("bumps",0))+1)


func _process(dt: float) -> void:
	_home(dt)
	_listen(dt)
	scan_wait = maxf(0.,scan_wait-dt)
	last_ping = maxf(0.,last_ping-dt)
	if pet_time > 0.:
		_stroke(dt)

	badges[0].visible = facts.has("relay_kit")
	badges[1].visible = facts.has("dispatch")
	badges[2].visible = facts.get("struck",0)>0 or game.director.beat=="to_end"


func _interact(id: String) -> void:
	var hud = game.hud
	match id:
		"supply":
			if facts.has("relay_kit"):
				hud.hint("Only the empty cases are left.")
				return
			facts["relay_kit"] = "taken"
			for item in game.player.interactables:
				if item.id == "supply": item.prompt = "Inspect empty cases"
			game.sound.cue("relay")
			hud.hint("Relay 6   ·   Spare plating, FM badge and a patrol recording. Scan it in the rear bay.",7.)
		"patch":
			var truck = game.marge
			if truck.hull >= 100.:
				hud.hint("Hull intact. The patches can wait.")
				return
			var patches := 1+int(facts.has("relay_kit"))
			if facts.get("patches",0)>=patches:
				hud.hint("No spare plates left.")
				return
			facts["patches"] = facts.get("patches",0)+1
			truck.hull = minf(100.,truck.hull+25.)
			truck.hull_changed.emit(truck.hull)
			game.sound.cue("bolt")
			hud.hint("Plate fitted   ·   Hull %d%%" % int(truck.hull))
		"pet":
			if pet_time > 0.: return
			pet_time = PET_LENGTH
			var offset: Vector3 = game.marge.body.get_global_transform_interpolated().affine_inverse()*game.camera.global_position-game.biscuit.position
			offset.y = 0.
			if offset.length()<.2: offset = game.biscuit.basis*Vector3.FORWARD
			pet_eye = game.biscuit.position+offset.normalized()*.97+Vector3.UP*1.19
			facts["biscuit"] = "petted"
			game.sound.attached(game.biscuit,Vector3.UP*.5,"scritch",-17.,.81)
		"coffee":
			if galley.boiling:
				hud.hint("Give it a moment. The kettle is on.")
				return
			if mugs.visible:
				hud.hint("The coffee is still hot.")
				return
			galley.brew()
			facts["coffee"] = "brewed"
			game.sound.cue("air")
			hud.hint("Kettle on",1.5)
		"share":
			if not meal.visible:
				hud.hint("The plate is empty.")
				return
			meal.hide()
			facts["meal"] = "shared"
			hud.caption("WREN" if hud.wren_known else "DOT","Here. You get half. And save the crust for Biscuit.")
		"chat":
			if last_ping > 0.: return
			last_ping = 6.
			if facts.has("dispatch") and not facts.has("warning_told"):
				facts["warning_told"] = true
				hud.caption("DOT","That patrol notice said bring her in alive. They didn't say what happens after.")
			elif game.director.beat == "chase":
				hud.caption("DOT","Save the questions. I need you on that gun.")
			else:
				chat = (last_chat+randi_range(1,CHAT.size()-1))%CHAT.size()
				last_chat = chat
				for line in CHAT[chat]: hud.caption("DOT",line)
		"scan":
			if scan_wait > 0.: return
			scan_wait = 5.
			game.sound.cue("static")
			var messages := ["Relay Six to all posts. No beds left. Leave the porch light on for stragglers.", "Anyone north of the pink, keep your lamps on. They move when it goes dark."]
			if facts.has("relay_kit") or facts.has("dispatch"):
				messages.push_front("Patrol Nine. Find the girl in the yellow coat. Collect her radio. No witnesses.")
				if not facts.has("intercept"):
					radio_index = 0
					facts["intercept"] = true
			var line: String = messages[radio_index%messages.size()]
			radio_index += 1
			hud.caption("TRANSMISSION",line)


func _make_glove(cabin: Node3D) -> void:
	cabin.add_child(pet_hand)
	pet_hand.hide()
	pet_hand.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var st := Kit.begin()
	var leather := Color("673e2a")
	var seam := Color("c28a4b")
	var cuff := Color("322a2b")
	var wrist := Vector3(.023,.0,.091)
	var elbow := Vector3(.43,-.23,.48)
	Kit.limb(st,wrist,elbow,.056,.092,10,Color("43524b"))
	for t in [.08,.15,.31,.34]:
		var r: float = .061+t*.042
		Kit.limb(st,wrist.lerp(elbow,t),wrist.lerp(elbow,t+.04),r,r,10,cuff if t<.2 else seam)
	Kit.limb(st,wrist,Vector3(0,0,-.039),.042,.054,10,leather)
	Kit.box(st,Transform3D(Basis(),Vector3(.007,.041,.012)),Vector3(.075,.019,.058),cuff)
	Kit.box(st,Transform3D(Basis(),Vector3(.007,.052,.012)),Vector3(.058,.006,.035),seam)
	Kit.limb(st,Vector3(-.019,0,.033),Vector3(-.068,-.02,-.01),.024,.019,8,leather)
	Kit.limb(st,Vector3(-.068,-.02,-.01),Vector3(-.072,-.034,-.045),.019,.014,8,cuff)
	_mesh(st,pet_hand)
	for j in 4:
		var finger := Node3D.new()
		finger.position = Vector3((j-1.5)*.025,0,-.027)
		pet_hand.add_child(finger)
		fingertips.append(finger)
		var length: float = [.086,.098,.089,.07][j]
		var knuckle := Vector3((j-1.5)*.003,-.009,-length*.51)
		var tip := Vector3(knuckle.x*2,-.032,-length)
		st = Kit.begin()
		Kit.limb(st,Vector3.ZERO,knuckle,.016,.014,8,leather)
		Kit.limb(st,knuckle,tip,.014,.011,8,cuff)
		Kit.limb(st,knuckle*.72,knuckle*.88,.015,.015,8,seam)
		_mesh(st,finger)


func _stroke(dt: float) -> void:
	var p = game.player
	var body: Node3D = game.marge.body
	var dog: Node3D = game.biscuit
	var cam: Camera3D = game.camera
	var view: Transform3D = body.get_global_transform_interpolated()
	var offset: Vector3 = view.affine_inverse()*cam.global_position-dog.position
	if p.mode!=p.Mode.RIG or p.frozen or p.conversation_frame or offset.length()>2.65 or Input.get_vector("move_left","move_right","move_forward","move_back").length()>.1:
		pet_hand.hide()
		pet_time = 0.
		return
	var old := pet_time
	pet_time = maxf(0.,old-dt)
	var t := PET_LENGTH-pet_time
	var weight := smoothstep(.0,.44,t)*smoothstep(.0,.41,pet_time)
	var gaze := dog.position+Vector3.UP*.63
	var look := Basis.looking_at(gaze-pet_eye)
	if not p.reduce_shake:
		var shot := view*Transform3D(look,pet_eye)
		cam.global_transform = cam.global_transform.interpolate_with(shot.orthonormalized(),weight)
	var reach := smoothstep(.12,.63,t)*smoothstep(.0,.45,pet_time)
	pet_hand.visible = reach>.001
	var phase := (t-.62)*TAU/.78
	var snout: Node3D = game.keepsakes.dog_parts["Snout"]
	var crown := dog.transform*snout.transform*Vector3(-.035+.02*sin(phase),.326,-.102+.07*cos(phase))
	var pull := Vector3(.39,-.35,-.22)
	var start := view.affine_inverse()*cam.global_transform*pull
	pet_hand.position = start.lerp(crown,reach)+Vector3.UP*.12*sin(PI*reach)
	pet_hand.basis = Basis(Vector3.UP,look.get_euler().y)*Basis(Vector3.RIGHT,-.08+.11*cos(phase))
	for i in 4:
		fingertips[i].rotation.x = -.19+.22*sin(phase*2.+i*.46)
	for tick in [1.96,1.18,.40]:
		if old>tick and pet_time<=tick: game.sound.attached(game.biscuit,Vector3.UP*.5,"scritch",-12.,randf_range(.9,1.13))


# A single quiet encounter after the bunk reveal. Never interrupt the light lesson.
func _listen(dt: float) -> void:
	if game.director.beat!="to_end" or game.director._failing:
		knock_delay = -1.
		return
	if game.hud.talking() or game.hud.asking() or game.player.frozen:
		knock_delay = -1.
		return
	if knock_delay>=0.:
		knock_delay -= dt
		if knock_delay<0.:
			_below("impact_wood_heavy_001",.57,-15.)
		return
	if heard_below or game.marge.position.z<game.director.END_Z+48.: return
	var sentry: Dictionary = game.night.stilts[5]
	var distance: float = game.marge.position.distance_to(sentry.pos)
	if distance>49.: return
	heard_below = true
	game.keepsakes.listening = 3.8
	game.keepsakes.startled_side = signf(game.marge.body.to_local(sentry.pos).x)
	_below("impact_metal_light_002",.49,-12.)
	knock_delay = .83


func _below(key: String, pitch: float, db: float) -> void:
	if game.sound.silent: return
	var knock := AudioStreamPlayer3D.new()
	game.marge.body.add_child(knock)
	knock.position = Vector3(game.keepsakes.startled_side*.91,1.22,.65)
	knock.unit_size = 4.
	knock.stream = game.sound.bank[key]
	knock.pitch_scale = pitch
	knock.volume_db = db
	knock.finished.connect(knock.queue_free)
	knock.play()

# A short trip to the stove, only while the player is at the wheel or camp is set.
var cook = preload("res://game/characters/road_actor.gd").new("DOT","stand")
var routine := -1.
var stove := false
var quiet := 0.
var crust_time := 0.
var decorations := Node3D.new()
var loaf := Node3D.new()
var spoon := Node3D.new()
var chat_target: Dictionary

func _domestic_setup(cabin: Node3D) -> void:
	cabin.add_child(cook)
	cook.hide()
	cook.cup.hide()
	cabin.add_child(decorations)
	cabin.add_child(loaf)
	cabin.add_child(spoon)
	loaf.hide()
	spoon.hide()
	for it in game.player.interactables:
		if it.id=="chat": chat_target = it
	var st := Kit.begin()
	for j in 9:
		var x := .742+.023*sin(j*.74)
		var z := 2.76+j*.182
		var pt := Vector3(x,3.37-.12*sin(PI*j/8.),z)
		Kit.beam(st,pt,pt+Vector3(0,-.094,.021),.008,Color("927746"))
		var paper := Transform3D(Basis(Vector3.RIGHT,.19*sin(j*12.)),pt+Vector3.DOWN*.124)
		Kit.box(st,paper,Vector3(.009,.131,.108),[Color("dc9945"),Color("e4c994"),Color("209287")][j%3])
		Kit.box(st,paper.translated_local(Vector3(-.009,.004,0)),Vector3(.008,.042,.056),Color("4a4740"))
		if j>0:
			Kit.beam(st,pt,Vector3(.742+.023*sin((j-1)*.74),3.37-.12*sin(PI*(j-1)/8.),z-.182),.007,Color("403223"))
	_mesh(st,decorations)
	st = Kit.begin()
	Kit.box(st,Transform3D.IDENTITY,Vector3(.112,.046,.089),Color("df9f51"))
	_mesh(st,loaf)
	st = Kit.begin()
	Kit.limb(st,Vector3.ZERO,Vector3.UP*.31,.012,.017,8,Color("c29154"))
	Kit.limb(st,Vector3.DOWN*.039,Vector3.UP*.01,.038,.029,8,Color("67432b"))
	_mesh(st,spoon)

func _home(dt: float) -> void:
	var d = game.director
	var m = game.marge
	var hud = game.hud
	var guest: bool = facts.wren=="stay"
	var calm: bool = d.beat in ["route","pre_chase"] and not d._failing and not game.player.frozen and not hud.talking() and not hud.asking()
	quiet = quiet+dt if calm else 0.
	decorations.visible = guest and facts.has("pennants")
	if guest and not facts.has("pennants") and quiet>6.:
		facts.pennants = true
		hud.caption("DOT","Those yours? On the string?")
		hud.caption("WREN","Bus tickets. I kept thinking one of them would get me back.")
		hud.caption("DOT","Here. One more. Mine still smells of diesel.")
		quiet = 0.
	if guest and not facts.has("grounded") and quiet>9. and m.charge<86. and not game.roadside.wren_watch:
		facts.grounded = true
		m.charge = minf(100.,m.charge+9.)
		game.sound.attached(m.body,Vector3(.73,2.6,5.1),"relay",-14.,.91)
		hud.caption("WREN","The aerial was grounding through the stove. Try it now.")
		hud.caption("DOT","I can hear the weather again.")
	if quiet>3. and int(facts.get("bumps",0))>=3 and not facts.has("dent_comment"):
		facts.dent_comment = true
		hud.caption("DOT","That’s three. You get the next dent out yourself.")
		quiet = 0.
	if facts.has("meal"): meal.hide()
	if not game.keepsakes.outside and facts.has("crust"):
		loaf.position = game.biscuit.position+game.biscuit.basis*Vector3(0,.18,-.49)
		loaf.visible = true
		crust_time += dt
		if crust_time>5.:
			facts.erase("crust")
			loaf.hide()
	else: loaf.hide()
	if not facts.has("crust_given") and facts.has("meal") and not game.keepsakes.outside and quiet>4.:
		facts.crust_given = true
		facts.crust = true
		game.sound.attached(game.biscuit,Vector3.UP*.2,"scritch",-17.,1.34)
	var safe: bool = (m.driver=="player" or m.camping) and d.beat=="route" and m.position.z>770. and not d._failing
	if routine<0. and safe and not facts.has("kitchen") and quiet>7. and game.run.distance>168. and game.player.mode==game.player.Mode.SEAT:
		routine = 0.
		facts.kitchen = true
	if routine<0.: return
	routine += dt
	if not safe or routine>=13.:
		cook.hide()
		spoon.hide()
		game.dot_node.show()
		routine = -1.
		if not chat_target.is_empty(): chat_target.pos = Vector3(.62,2.64,-2.64)
		return
	var going := routine<6.5
	var s := minf(routine,13.-routine)
	var path := smoothstep(.53,4.53,s)
	cook.visible = s>.14
	game.dot_node.visible = not cook.visible
	cook.position = Vector3(lerpf(.56,.03,smoothstep(.05,1.34,s)),1.4-.34*(1.-smoothstep(0.,.72,s)),-3.14+4.58*path)
	cook.rotation.y = lerp_angle(PI if going else 0.,PI*.5,smoothstep(4.,4.87,s))
	if not chat_target.is_empty(): chat_target.pos = cook.position+Vector3.UP*1.16
	cook.perform(dt,hud.current_who=="DOT" and hud.talking(),m.body.to_global(Vector3(-.92,2.4,1.45)),hud.mouth_open())
	var gait := sin(routine*8.)*smoothstep(.5,1.,s)*(1.-smoothstep(3.9,4.55,s))
	var stir := smoothstep(4.18,4.89,s)
	cook.spine.position.x = .028*gait
	cook.spine.rotation.x = -.07-.2*stir
	for i in 2:
		var bone := i*3
		var step := gait*(-1. if i else 1.)
		cook.legs.set_bone_pose_position(bone,cook.legs.get_bone_rest(bone).origin)
		cook.legs.set_bone_pose_rotation(bone,Quaternion(Vector3.RIGHT,.52*step))
		cook.legs.set_bone_pose_rotation(bone+1,Quaternion(Vector3.RIGHT,-.48*maxf(0.,step)))
		cook.legs.set_bone_pose_rotation(bone+2,Quaternion(Vector3.RIGHT,-.38*step))
		cook.arms[i].rotation.x = -.41*step+stir*(1.09+.14*sin(routine*5.) if i==1 else .49)
	spoon.visible = stir>.68
	spoon.position = Vector3(-.95+.05*cos(routine*5.),2.49,1.42+.05*sin(routine*5.))
	var hand: Vector3 = m.body.to_local(cook.wrists[1].global_position)
	var grip: Vector3 = hand-spoon.position
	if grip.length()>.03: spoon.basis = Basis(Quaternion(Vector3.UP,grip.normalized())).scaled_local(Vector3(1.,grip.length()/.27,1.))
	if not stove and routine>5.:
		stove = true
		if not mugs.visible:
			galley.brew()
			facts.coffee = "brewed"
		elif calm:
			hud.caption("DOT","Bread’s catching. Give me a straight bit of road.")
