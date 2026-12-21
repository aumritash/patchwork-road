extends Node3D
## The two forward ploughs double as a marksman and a mobile workshop.
const Kit := preload("res://game/world/mesh_kit.gd")
const Cab := preload("res://game/vehicle/cockpit.gd")
var game
var pack
var m
var p
var target := {}
var raiding := false
var elapsed := 0.
var returning := false
var cut := false
var prior_pitch := 0.
var join_time := 0.
var time_left := 0.
var warned := 0.
var service := 0.
var repairs := 2
var aid := {}
var tech := {}
var sniper := {}
var aim := 0.
var cooldown := 9.
var aimed_at := Vector3.ZERO
var tracer: MeshInstance3D
var welder: MeshInstance3D
var contact := 0.
var flash := 0.

func setup(scene) -> void:
	game = scene
	p = game.player
	m = game.marge
	pack = game.pickers
	for c in [Color("ff6631"),Color("9cffff")]:
		var st := Kit.begin()
		Kit.limb(st,Vector3.ZERO,Vector3.FORWARD,.014,.009,6,c)
		var ray := Cab.mesh(self,"Signal",st,true)
		ray.hide()
		if not tracer: tracer = ray
		else: welder = ray
	pack.winding_up.connect(func(node):
		if node==sniper.get("node"): _cancel_shot())
	pack.hull_strike.connect(func(_zone):
		if raiding: time_left = minf(time_left,1.2))

func outfit(b: Dictionary) -> void:
	var side: float = signf(b.slot[0])
	var st := Kit.begin()
	var a := Vector3(.61*side,1.42,-.15)
	if side<0.:
		b.job = "shooter"
		Kit.limb(st,a,a+Vector3.UP*.91,.075,.044,8,Cab.INK)
		Kit.limb(st,a+Vector3.UP*.87,a+Vector3(.03,.87,1.5),.106,.044,9,Cab.INK)
		Kit.limb(st,a+Vector3(.03,.87,1.38),a+Vector3(.03,.87,1.52),.081,.081,8,Color("d45b2e"))
	else:
		b.job = "mechanic"
		Kit.box(st,Transform3D(Basis(),a+Vector3.UP*.39),Vector3(.84,.86,.55),Color("256b69"))
		for z in [-.29,.29]:
			for s in [Vector3(.5,.125,.025),Vector3(.125,.5,.025)]:
				Kit.box(st,Transform3D(Basis(),a+Vector3(0,.39,z)),s,Cab.BONE)
	b.tool = Cab.mesh(b.node,"Specialist",st)

func _input(event: InputEvent) -> void:
	if get_tree().paused or game.director.beat!="chase" or game.director._failing: return
	if not event.is_action_pressed("interact"): return
	if raiding:
		get_viewport().set_input_as_handled()
		if elapsed>=.58 and not returning:
			cut = true
			game.sound.attached(target.node,Vector3.UP*1.4,"ratchet",-9.,.71)
			_return()
	elif not p.frozen and Input.is_action_pressed("sprint"):
		var near := _nearest()
		if not near.is_empty():
			_board(near)
			get_viewport().set_input_as_handled()

func _nearest() -> Dictionary:
	if p.mode!=p.Mode.RIG or p.rung>0. or m.body.to_local(game.camera.global_position).y<5.14: return {}
	var best := {}
	var radius := 6.3
	for b in pack.buggies:
		if b.state!="chase" or b.get("rook",false) or b.retreat>0. or b.limp>0.: continue
		var gap: float = (b.pos+Vector3.UP*2.3).distance_to(game.camera.global_position)
		if gap<radius:
			radius = gap
			best = b
	return best

func _board(b: Dictionary) -> void:
	target = b
	b.occupied = true
	raiding = true
	prior_pitch = p.pitch
	p.frozen = true
	elapsed = 0.
	time_left = 3.25
	returning = false
	cut = false
	if pack.raid.source==b: pack.raid.release_line(m)
	game.hud.hint("On the cage   /   [E] Cut the fuel line and jump back",3.2)
	game.sound.cue("air")

func _return() -> void:
	returning = true
	elapsed = 0.
	if cut:
		target.disarmed = true
		target.engine = true
		game.director.facts.sabotage = int(game.director.facts.get("sabotage",0))+1
		if not game.director.facts.has("bolt_gun"):
			game.director.facts.bolt_gun = true
			game.yard._restyle()
			game.hud.hint("Picker bolt gun mounted   /   Double shot every other trigger pull",4.)
		else: game.hud.hint("Fuel line severed   /   Rig disabled",2.)

func _finish() -> void:
	target.occupied = false
	if cut and target.state=="chase":
		target.limp = 6.
		target.hp = maxi(1,int(target.hp)-2)
	p.raid_weight = 0.
	p.pitch = prior_pitch
	if not game.director._failing and game.director.beat!="end" and not p.conversation_frame: p.frozen = false
	raiding = false
	target = {}

func _transfer(dt: float) -> void:
	if not is_instance_valid(target.node) or game.director._failing or game.director.beat!="chase":
		_finish()
		return
	time_left -= dt
	elapsed += dt
	if not returning and (target.state!="chase" or time_left<=0. or target.pos.distance_to(m.position)>10. or pack.recalled):
		_return()
	var t := smoothstep(0.,.55,elapsed)
	p.raid_weight = 1.-t if returning else t
	p.raid_eye = target.node.to_global(Vector3(0,3.45,.89))
	if not returning and elapsed>=.55 and elapsed-dt<.55:
		game.sound.attached(target.node,Vector3.UP*1.86,"impact_metal_heavy_003",-10.,.87)
		p.shake(.18)
	if returning and elapsed>=.55:
		game.sound.cue("step")
		_finish()

func _cancel_shot() -> void:
	tracer.hide()
	sniper = {}
	cooldown = 10.
	aim = 0.

func _available(b: Dictionary) -> bool:
	return not b.is_empty() and is_instance_valid(b.node) and b.state=="chase" and not b.get("occupied",false) and not b.get("disarmed",false) and not b.engine and b.limp<=0. and b.retreat<=0.

func _aim(dt: float) -> void:
	flash = maxf(0.,flash-dt)
	if flash==0. and sniper.is_empty(): tracer.hide()
	cooldown -= dt
	if cooldown>0.: return
	if sniper.is_empty():
		if not pack.threat.is_empty() or not pack.raid.source.is_empty(): return
		for b in pack.buggies:
			if b.get("job","")!="shooter" or not _available(b) or b.pos.distance_to(m.position)>24.: continue
			sniper = b
			aim = 1.95 if pack.lookout else 1.52
			pack._ram_timer = maxf(pack._ram_timer,aim+.33)
			aimed_at = m.body.to_global(Vector3(-1.5,2.65,-4.3))
			game.hud.hint("Rifle on the left   /   Swerve, brake or smoke",aim)
			game.sound.attached(b.node,Vector3.UP*2.3,"ratchet",-8.,1.18)
			break
		return
	if not _available(sniper):
		_cancel_shot()
		return
	aim -= dt
	var muzzle: Vector3 = sniper.node.to_global(Vector3(-.58,2.29,1.37))
	if aim>.72:
		aimed_at = m.body.to_global(Vector3(-1.5,2.65,-4.3))+m.forward()*m.speed*.72
	var end: Vector3 = aimed_at-m.forward()*m.speed*clampf(aim,0.,.72)
	tracer.show()
	Cab.span(tracer,muzzle,end)
	if aim>0.: return
	var miss: float = aimed_at.distance_to(m.body.to_global(Vector3(-1.5,2.65,-4.3)))
	game.sound.world_cue("throw",muzzle,-7.,1.8,15.)
	if miss<1.05 and not m.safe:
		game.sound.attached(m.body,Vector3(-1.5,2.65,-4.3),"impact_metal_heavy_003",-9.,1.2)
		game.roadside.break_part("tyre" if m.broken.has("mirror0") else "mirror0")
		game.engine_life._hit("LEFT")
		p.shake(.19)
	else: game.hud.hint("Shot missed",1.)
	_cancel_shot()
	flash = .1
	tracer.show()

func _service(dt: float) -> void:
	welder.hide()
	if repairs<=0: return
	if aid.is_empty():
		for b in pack.buggies:
			if b.get("job","")=="mechanic" and _available(b): tech = b
		if not _available(tech): return
		for b in pack.buggies:
			if b==tech or b.state!="chase" or b.hp>=4 or b.get("occupied",false) or b.get("mended",false): continue
			if b.pos.distance_to(tech.pos)>17.: continue
			aid = b
			service = 0.
			join_time = 0.
			tech.assist = b
			game.hud.hint("Green workshop approaching   /   Hit it to stop repairs",2.)
			break
		return
	join_time += dt
	if join_time>6. or not _available(tech) or not is_instance_valid(aid.node) or aid.state!="chase" or aid.get("occupied",false) or tech.pos.distance_to(aid.pos)>25.:
		_stop_aid()
		return
	if tech.pos.distance_to(aid.pos)>6.: return
	service += dt
	welder.show()
	Cab.span(welder,tech.pos+Vector3.UP*1.91,aid.pos+Vector3.UP*1.5)
	if service>2.25:
		aid.hp = mini(4,aid.hp+1)
		aid.mended = true
		aid.engine = false
		if is_instance_valid(aid.smoke):
			aid.smoke.queue_free()
			aid.smoke = null
		repairs -= 1
		game.sound.attached(tech.node,Vector3.UP*1.8,"bolt",-9.,1.)
		_stop_aid()

func _stop_aid() -> void:
	tech.erase("assist")
	aid = {}
	tech = {}
	welder.hide()

func _physics_process(dt: float) -> void:
	if raiding: _transfer(dt)
	if game.director.beat!="chase" or game.director._failing or pack.recalled or pack.disarray>0.:
		if not sniper.is_empty(): _cancel_shot()
		if not aid.is_empty(): _stop_aid()
		tracer.hide()
		return
	warned -= dt
	if not raiding and not p.frozen and warned<=0. and not _nearest().is_empty():
		game.hud.hint("[LS + X] Jump to buggy   /   [X] Sabotage" if game.hud.pad else "[Shift + E] Jump to the nearest buggy   /   [E] Sabotage",2.5)
		warned = 7.
	_aim(dt)
	_service(dt)
	contact -= dt
	for i in pack.buggies.size():
		var a: Dictionary = pack.buggies[i]
		if a.state not in ["chase","ram"]: continue
		for j in range(i):
			var b: Dictionary = pack.buggies[j]
			if b.state not in ["chase","ram"]: continue
			var offset: Vector3 = a.pos-b.pos
			if offset.length_squared()>5.29 or offset.length_squared()<.001: continue
			var push := offset.normalized()*(2.3-offset.length())*.5
			a.pos += push
			b.pos -= push
			if contact<=0. and absf(a.speed-b.speed)>5.:
				contact = .65
				game.sound.world_cue("impact_metal_heavy_003",a.pos,-12.,.78,13.)
				a.roll = .21
				b.roll = -.21
				var fast: Dictionary = a if a.speed>b.speed else b
				fast.speed *= .74
