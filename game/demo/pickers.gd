extends Node3D
## The Picker raiders: spiked dune buggies that run Marge down in Sunbleach.
##
## Each buggy holds a slot around her, closes in, and every few
## seconds one of them swings in to ram. Four harpoon hits wreck a buggy; so
## does running it into something solid. None of them will cross the Seam:
## they need glare fuel, which only burns in Sunbleach, so they brake hard at
## the pink and sit there (docs/lore/world.md, "grain-locked fuel").
##
## Buggies drive like Marge does (bicycle model on the terrain's height), only
## lighter, quicker and twitchier.

signal alert(message: String)
signal chatter(who: String, words: String)
const CALLS := [
	["BULL","That bumper's mine!","Still got one good wheel!"],
	["SNARE","Hold her steady. I'll hook the axle.","Got another line for you."],
	["KITE","Get me alongside. I'm going over!","You missed me, old girl!"],
]
var radio_cool := 0.
var last_kind := -1
signal captain_fled
signal winding_up(car: Node3D)
signal hull_strike(zone: String)
signal specialist(b: Dictionary)
signal impact_at(at: Vector3)
signal rammed(damage: float)
signal wrecked(count_left: int)
signal destroyed_at(position: Vector3)
var struck_body: Node3D

const MeshKit := preload("res://game/world/mesh_kit.gd")
const Threats := preload("res://game/world/threats.gd")
const Seam := preload("res://game/world/seam.gd")
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const MargeScript := preload("res://game/demo/marge.gd")
const SolidGrid := preload("res://game/demo/solid_grid.gd")

const WHEELBASE := 2.6
const TOP := 27.0
const ACCEL := 9.0
const BRAKE_DECEL := 15.0
const HIT_RADIUS := 2.0
const HITS_TO_WRECK := 4
const REINFORCE_DELAY := 1.35
const RAM_DAMAGE := 6.0
## Where buggies like to sit, in Marge's frame: [metres right, metres behind].
const SLOTS := [[-5.8, -9.5], [3.95, -10.5], [0., 16.], [-6.4, 5.], [4.1, 5.]]
const ZONES := ["REAR","LEFT","FRONT","RIGHT"]
const WINDUP := 1.2
const CHARGE := 3.4
var _roles := {}
var _front_right := false
var weapon_mods: Array[String] = []
var tethered: Dictionary = {}
var return_line := MeshInstance3D.new()
var cable := MeshInstance3D.new()
var twin_target: Dictionary = {}
var pull_time := 0.
var _sector := 0
var _next_special := 1
var recalled := false
var lookout := false
var disarray := 0.
var blockade := false
var pincer := 0.
signal roadblock(position: Vector3, yaw: float)
var threat: Dictionary = {}


func recall() -> void:
	recalled = true
	pincer = 0.
	_drop_hook()
	threat = {}
	raid.release_line(marge)
	for b in buggies:
		if b.state == "ram": b.state = "chase"

var marge: MargeScript
var physics
var solids: SolidGrid
var buggies: Array[Dictionary] = []
var raid := preload("res://game/demo/raid.gd").new()
var attack_kind := 0
var player_wreck := false
var _seed := 11
var _ram_timer := 5.0
var _clock := 0.0
var _next_arrival := 0.0


func _ready() -> void:
	add_child(raid)
	var st := MeshKit.begin()
	MeshKit.limb(st,Vector3.ZERO,Vector3.FORWARD,.039,.039,6,Color("53d9cd"))
	cable.mesh = MeshKit.finish(st,MeshKit.glow())
	add_child(cable)
	return_line.mesh = cable.mesh
	add_child(return_line)
	cable.hide()
	return_line.hide()


func _drop_hook() -> void:
	tethered = {}
	twin_target = {}
	pull_time = 0.
	cable.hide()
	return_line.hide()


func _hook(b: Dictionary) -> void:
	if recalled or "winch" not in weapon_mods: return
	if "twin" in weapon_mods and not tethered.is_empty() and tethered!=b and tethered.state in ["ram","chase"]:
		twin_target = tethered
	else:
		twin_target = {}
	tethered = b
	pull_time = 2.1
	if "coil" in weapon_mods:
		b.limp = maxf(b.limp,1.75)
		b.state = "chase"


func _segment(mesh:MeshInstance3D,a:Vector3,b:Vector3) -> void:
	var span := a.distance_to(b)
	mesh.visible = span>.01
	if not mesh.visible: return
	mesh.position = a
	mesh.look_at(b,Vector3.UP if absf(a.y-b.y)<span*.99 else Vector3.RIGHT)
	mesh.scale.z = span

func _pull(dt: float) -> void:
	if tethered.is_empty(): return
	pull_time -= dt
	if pull_time<=0. or tethered.state not in ["ram","chase"] or (not twin_target.is_empty() and twin_target.state not in ["ram","chase"]):
		_drop_hook()
		return
	var start: Vector3 = marge.turret.get_node("TurretMesh").to_global(Vector3.UP*.82) if twin_target.is_empty() else twin_target.pos+Vector3.UP*1.35
	var end: Vector3 = tethered.pos+Vector3.UP*1.35
	var length := start.distance_to(end)
	if length>38. or length<2.8:
		_drop_hook()
		return
	var pivot := start
	return_line.hide()
	if solids:
		var mid := start.lerp(end,.5)
		var nearest := length
		for c in solids.query(mid.x,mid.z,length*.5):
			var center := Vector2(c.x,c.y)
			var contact := Geometry2D.get_closest_point_to_segment(center,Vector2(start.x,start.z),Vector2(end.x,end.z))
			var dist := contact.distance_to(Vector2(start.x,start.z))
			if dist<1. or dist>=nearest or dist>length-1. or contact.distance_to(center)>=c.z: continue
			var normal := (contact-center).normalized()
			if normal.is_zero_approx(): normal = Vector2(end.z-start.z,start.x-end.x).normalized()
			var edge := center+normal*(c.z+.08)
			pivot = Vector3(edge.x,lerpf(start.y,end.y,dist/length),edge.y)
			nearest = dist
	if pivot!=start:
		if start.distance_to(pivot)+pivot.distance_to(end)>38.:
			impact_at.emit(pivot)
			_drop_hook()
			return
		_segment(return_line,start,pivot)
	_segment(cable,pivot,end)
	var strength := minf(5.,length*.48)*dt
	tethered.pos += (pivot-end).normalized()*strength
	if not twin_target.is_empty():
		twin_target.pos += ((end if pivot==start else pivot)-start).normalized()*strength
		if length<4.2:
			for buggy in [tethered,twin_target]:
				buggy.limp = 2.5
				buggy.state = "chase"
				buggy.roll = .36
			impact_at.emit(start.lerp(end,.5))
			for buggy in [tethered,twin_target]:
				if buggy.hp==1 and not buggy.get("rook",false):
					player_wreck = true
					_wreck(buggy)
					player_wreck = false
			_drop_hook()


func disengage() -> void:
	recall()
	for b in buggies:
		if b.state in ["ram","chase"]: b.state = "brake"


# Only the director's chase beat requests replacements. A new arrival never
# postpones an existing attack, even if the player keeps wrecking buggies.
func reinforce(delta: float) -> bool:
	if recalled or alive() >= SLOTS.size() or buggies.any(func(b): return b.state == "brake"):
		_next_arrival = REINFORCE_DELAY
		return false
	_next_arrival -= delta
	if _next_arrival > 0. or Seam.d(marge.position.x,marge.position.z) >= 0.:
		return false
	_next_arrival = REINFORCE_DELAY
	spawn_wave(1,55.)
	return true


## Bring `count` buggies in from behind, `back` metres back down the road.
func spawn_wave(count: int, back: float) -> void:
	var free := SLOTS.duplicate()
	for b in buggies:
		if b.state in ["chase","ram"]:
			free.erase(b.slot)
	if buggies.is_empty():
		_ram_timer = 3.5
		_next_arrival = REINFORCE_DELAY
	for i in mini(count,free.size()):
		var slot: Array = free[i]
		var node := Threats.buggy(_seed)
		var role: int = _roles.get(slot[0],_seed%3)
		_roles[slot[0]] = role
		_add_picker_kit(node.get_node("Body"),role)
		_seed += 1
		add_child(node)
		physics.car_proxy(node)
		var z: float = marge.position.z + back + i * 7.0
		var lane: float = slot[0] * 0.6
		var p := Route.point(z) + Route.right(z) * lane
		# Spawn behind any buggy still closing on this lane.
		while buggies.any(func(other): return other.pos.distance_squared_to(p)<36.):
			z += 7.
			p = Route.point(z) + Route.right(z) * lane
		p.y = Ground.height(p.x,p.z)
		var f := Route.forward(z)
		node.position = p
		node.rotation.y = atan2(-f.x,-f.z)
		node.reset_physics_interpolation()
		var wheels: Array[Node3D] = []
		for c in node.get_children():
			if c.has_meta("radius"):
				wheels.append(c)
		buggies.append({
			"node": node, "pos": p, "yaw": atan2(-f.x, -f.z), "speed": maxf(marge.speed + 6.0, 14.0),
			"steer": 0.0, "kind": role, "limp": 0., "retreat": 0., "retreated": false, "returned": false, "engine": false, "hp": HITS_TO_WRECK, "state": "chase", "slot": slot, "ram": 0.0, "spin": 0.0,
			"wheels": wheels, "roll": 0.0, "smoke": null, "age": 0.0,
		})
		if slot[1]<0.: specialist.emit(buggies.back())


# Give the captain one of the five slots. Twin brass horns, a white prow
# and a crown of aerials make his car readable through the dust.
func lead_wave(back: float) -> void:
	_seed += posmod(1-_seed,3)
	# Split ploughs lead the formation. The raised rigs stay by the stern.
	for lane in SLOTS:
		_roles[lane[0]] = 0 if lane[1]!=5. else (1 if lane[0]<0. else 2)
	spawn_wave(SLOTS.size(),back)
	var boss := buggies[2]
	boss["rook"] = true
	boss.kind = 0
	var body: Node3D = boss.node.get_node("Body")
	# Keep the breakable fenders. Hide the ordinary sail or winch on the flagship.
	for key in ["LeftKit","RightKit"]:
		var frame: Node3D = body.get_node(key)
		frame.get_child(0).hide()
		var plate := MeshKit.begin()
		MeshKit.box(plate,Transform3D(Basis(Vector3.RIGHT,-.17),Vector3(0,.05,-.25)),Vector3(.75,.19,2.18),Color("b64a29"))
		var panel := MeshInstance3D.new()
		panel.mesh = MeshKit.finish(plate)
		frame.add_child(panel)
	var st := MeshKit.begin()
	var amber := MeshKit.begin()
	var cream := Color("f8dda2")
	var soot := Color("262331")
	var copper := Color("cb6232")
	for s: float in [-1.,1.]:
		var bow := Transform3D(Basis(Vector3.UP,s*.34),Vector3(s*.68,1.,-2.56))
		MeshKit.box(st,bow,Vector3(1.42,1.08,.24),cream)
		for j in 4:
			MeshKit.beam(st,bow*Vector3(j*.29-.53,-.48,-.14),bow*Vector3(j*.29-.28,.49,-.14),.131,soot)
		var base := Vector3(s*.83,1.6,-1.58)
		var tip := Vector3(s*1.76,2.05,-1.27)
		MeshKit.limb(st,base,tip,.26,.16,8,copper)
		MeshKit.limb(st,tip,Vector3(s*1.9,2.96,-1.46),.16,.02,8,cream)
		MeshKit.limb(st,Vector3(s*.75,1.,1.4),Vector3(s*.98,3.3,1.56),.16,.12,9,soot)
		MeshKit.limb(st,Vector3(s*.79,2.56,.15),Vector3(s*.79,2.52,-.81),.11,.36,12,copper)
		MeshKit.limb(st,Vector3(s*.79,2.52,-.81),Vector3(s*.79,2.52,-.82),.31,.31,12,soot)
		MeshKit.beam(st,Vector3(s*.9,1.4,1.48),Vector3(s*1.42,4.7,1.89),.054,cream)
	MeshKit.box(st,Transform3D(Basis(),Vector3(0,2.88,.21)),Vector3(1.57,.32,.48),soot)
	for j in 5:
		MeshKit.box(st,Transform3D(Basis(),Vector3(.34*(j-2),3.16,.2)),Vector3(.19,.36,.46),cream)
		MeshKit.box(amber,Transform3D(Basis(),Vector3(.31*(j-2),2.89,-.072)),Vector3(.233,.156,.14),Color("ffa632"))
	var crest := MeshInstance3D.new()
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://game/shaders/patina.gdshader")
	finish.set_shader_parameter("enamel",.86)
	crest.mesh = MeshKit.finish(st,finish)
	crest.name = "Crown"
	body.add_child(crest)
	var lamps := MeshInstance3D.new()
	lamps.mesh = MeshKit.finish(amber,MeshKit.glow())
	crest.add_child(lamps)


func alive() -> int:
	var n := 0
	for b in buggies:
		if b["state"] == "chase" or b["state"] == "ram":
			n += 1
	return n


func clear() -> void:
	_drop_hook()
	raid.release_line(marge)
	attack_kind = 0
	recalled = false
	blockade = false
	pincer = 0.
	disarray = 0.
	_roles.clear()
	_front_right = false
	_sector = 0
	_next_special = 1
	threat = {}
	for b in buggies.duplicate():
		if b.has("wreck_body"): physics.retire(b.wreck_body)
		else: (b["node"] as Node).queue_free()
	buggies.clear()
	for f in debris: physics.retire(f)
	debris.clear()


## A harpoon reaching `p`: does it hit a buggy? Returns true if it did.
func harpoon_hit(p: Vector3) -> bool:
	struck_body = null
	if raid.hit(p) and (raid.rider.visible or p.distance_to(raid.anchor)>1.7):
		raid.release_line(marge)
		alert.emit("Line cut")
		return true
	for b in buggies:
		if b.state not in ["chase","ram"]:
			continue
		var c: Vector3 = Vector3(b["pos"]) + Vector3(0.0, 0.9, 0.0)
		var point := Basis(Vector3.UP,-float(b.yaw))*(p-Vector3(b.pos))
		var kit_hit: bool = not b.get("disarmed",false) and b.kind!=0 and absf(point.x)>.39 and absf(point.x)<1.72 and point.y>1.95 and point.y<3.75 and absf(point.z)<1.04
		if c.distance_to(p) < HIT_RADIUS or kit_hit:
			struck_body = b.node
			physics.dent_car(b.node,p,13.)
			if raid.source == b: raid.release_line(marge)
			if b.has("job") and point.y>1.37 and not b.get("disarmed",false):
				b.disarmed = true
				_throw_part(b.tool,signf(b.slot[0]),b.speed)
				alert.emit("Rifle disabled" if b.job=="shooter" else "Workshop disabled")
			if kit_hit:
				b.disarmed = true
				b.state = "chase"
				for side in [-1.,1.]:
					_throw_part(b.node.get_node_or_null("Body/LeftKit" if side<0. else "Body/RightKit"),side,b.speed)
				alert.emit("Boarding rig broken" if b.kind==2 else "Tow winch broken")
			elif absf(point.x)>.69 and point.y<1.18:
				var closest: Node3D
				for wheel in b.wheels:
					if not closest or wheel.global_position.distance_squared_to(p)<closest.global_position.distance_squared_to(p): closest = wheel
				var torn: bool = closest and (closest.has_meta("flat") or "winch" in weapon_mods)
				if torn:
					b.wheels.erase(closest)
					_throw_part(closest,signf(point.x),b.speed)
					b["axle"] = signf(point.x)
					impact_at.emit(p)
				elif closest:
					closest.scale *= Vector3(1.16,.73,.73)
					closest.set_meta("flat",true)
				b.limp = 2.6
				b.steer = signf(point.x)*.42
				b.state = "chase"
				alert.emit("Wheel torn free" if torn else "Tire punctured")
			elif point.z>.69 and absf(point.x)<.63 and point.y>1.1:
				b.engine = true
				b.limp = 1.45
				b.state = "chase"
				alert.emit("Engine damaged")
			elif point.y>1.37 and absf(point.x)>.72:
				b.limp = 4.
				b.state = "chase"
				if b.get("leaking",false) and not b.get("rook",false):
					b.hp = 1
					impact_at.emit(b.pos)
					alert.emit("Tank ruptured")
				else:
					b["leaking"] = true
					alert.emit("Fuel leak   /   Hit the tank again")
			b["hp"] = int(b["hp"]) - 1
			b["speed"] = float(b["speed"]) * 0.7
			b["roll"] = 0.25
			if b.hp>0: _hook(b)
			if b.hp==2 or b.hp==1 or "anchor" in weapon_mods:
				var side := -1. if point.x<0. else 1.
				var part: Node3D = b.node.get_node_or_null("Body/LeftKit" if side<0 else "Body/RightKit")
				if part: _throw_part(part,side,b.speed)
			if b.hp==2 and b.get("rook",false) and not b.get("rally",false):
				b["rally"] = true
				b.slot = [0.,16.]
				for escort in buggies:
					if escort==b or escort.state!="chase" or escort.limp>0.: continue
					escort.retreat = 0.
					escort["screen"] = 6.
				alert.emit("Rook is falling back   /   Escorts closing on both doors")
			if b.hp==1 and b.get("disarmed",false) and b.has("axle") and not b.get("rook",false):
				b.state = "escape"
				b.age = 0.
				if b==tethered or b==twin_target: _drop_hook()
				alert.emit("Disabled Picker breaking away")
				return true
			if b.hp == 1:
				# Give a damaged driver one chance to break off without freeing another slot.
				if Seam.d(marge.position.x,marge.position.z)<-72.:
					b.state = "chase"
					b.retreated = true
					b.retreat = 1.5 if b.kind==0 else 2.8
				var smoke := Threats.make_puffs(Threats.SMOKE,.65,2.,.85,13)
				smoke.position = Vector3(0,1.2,1.4)
				b.node.add_child(smoke)
				b.smoke = smoke
			if int(b.hp)<=0 and b.get("rook",false):
				b.state = "escape"
				b.age = 0.
				_throw_part(b.node.get_node_or_null("Body/Crown"),1.,b.speed)
				alert.emit("Rook is breaking off")
				disarray = 8.
				pincer = 0.
				raid.release_line(marge)
				for other in buggies:
					if other.state=="ram": other.state = "chase"
				captain_fled.emit()
			elif int(b["hp"]) <= 0:
				player_wreck = true
				_wreck(b)
				player_wreck = false
			return true
	return false


# Roles still determine who can throw a line. Any driver can sideswipe.
# Only commit once the attacking car has actually reached the relevant lane.
func _schedule_attack() -> void:
	_ram_timer = .28
	var ready: Array[Dictionary] = []
	for b in buggies:
		if b.state != "chase" or b.limp > 0. or b.retreat > 0. or b.get("occupied",false) or b.has("assist"): continue
		if b.pos.distance_squared_to(marge.position) < 29.*29.: ready.append(b)
	if ready.is_empty(): return
	if attack_kind != 0:
		for b in ready:
			if b.get("disarmed",false) or b.kind != attack_kind or b.slot[1]<0. or (b.pos-marge.position).dot(marge.forward())>2.: continue
			_call_out(b)
			raid.launch(b,marge)
			alert.emit("Boarder! Shoot the rider or cable" if b.kind==2 else "Tow cable! Shoot the line to break free")
			_next_special = 3-attack_kind
			attack_kind = 0
			_ram_timer = 4.15
			return
	for offset in ZONES.size():
		var index := (_sector+offset)%ZONES.size()
		var zone: String = ZONES[index]
		if zone=="FRONT":
			ready.sort_custom(func(a,b): return a.slot[0]>b.slot[0] if _front_right else a.slot[0]<b.slot[0])
		for b in ready:
			var rel: Vector3 = b.pos-marge.position
			var lateral := rel.dot(marge.right())
			var lead := rel.dot(marge.forward())
			match zone:
				"REAR":
					if b.slot[0]!=0. or lead > -10. or absf(lateral)>3.: continue
				"FRONT":
					if b.slot[1]>0. or lead < 8. or marge.speed < 6.: continue
				"LEFT","RIGHT":
					if b.slot[1]!=5. or absf(lead)>6. or absf(lateral)<3.25 or (lateral>0.)!=(zone=="RIGHT"): continue
			_sector = (index+1)%ZONES.size()
			if zone=="FRONT": _front_right = not _front_right
			b.zone = zone
			b.state = "ram"
			b.ram = WINDUP+CHARGE+(.6 if lookout else 0.)
			b.urgency = 0.
			threat = b
			winding_up.emit(b.node)
			if b.kind == 0 and zone=="REAR": _call_out(b)
			attack_kind = _next_special
			_ram_timer = 4.85
			return


func _call_out(b: Dictionary) -> void:
	if radio_cool>0. or last_kind == b.kind or b.get("rook",false): return
	last_kind = b.kind
	chatter.emit(CALLS[b.kind][0],CALLS[b.kind][1])
	radio_cool = 4.


# A pair of ploughs sprint ahead while the two cable cars close in.
# Only the vehicle that actually reaches the drop point can deploy a barrier.
func _tactics(dt: float) -> void:
	disarray = maxf(0.,disarray-dt)
	if recalled or disarray>0.: return
	if not blockade and marge.position.z< -230. and marge.position.z> -395. and marge.speed>7. and alive()>=4:
		blockade = true
		pincer = 6.
		alert.emit("Two ploughs pulling ahead   /   Watch for a roadblock")
	if pincer<=0.: return
	pincer = maxf(0.,pincer-dt)
	for b in buggies:
		if b.state!="chase" or b.slot[1]>0. or b.retreat>0. or b.limp>0.: continue
		var offset: Vector3 = b.pos-marge.position
		if offset.dot(marge.forward())<28. or absf(offset.dot(marge.right()))>2.9: continue
		var side := "LEFT" if offset.dot(marge.right())<0. else "RIGHT"
		roadblock.emit(b.pos-marge.forward()*3.,b.yaw)
		alert.emit("Barrier on the "+side+"   /   Shoot it or steer around")
		pincer = 0.
		return


func _physics_process(delta: float) -> void:
	if marge == null:
		return
	for j in range(debris.size()-1,-1,-1):
		if not is_instance_valid(debris[j]) or debris[j].is_queued_for_deletion(): debris.remove_at(j)
	_pull(delta)
	_tactics(delta)
	_clock += delta
	radio_cool = maxf(0.,radio_cool-delta)
	_ram_timer -= delta
	if not threat.is_empty() and threat.state != "ram": threat = {}
	if _ram_timer <= 0.0 and disarray<=0. and pincer<=0. and not recalled and threat.is_empty() and raid.source.is_empty():
		_schedule_attack()
	if raid.advance(delta,marge):
		_ram_timer = maxf(_ram_timer,1.35)
		var flank := "RIGHT" if raid.side>0. else "LEFT"
		marge.take_ram(flank,6.)
		hull_strike.emit(flank)
		impact_at.emit(marge.body.to_global(raid.socket))
		rammed.emit(6.)
		alert.emit("Boarder smashed the cabin fittings")
	for i in range(buggies.size()-1,-1,-1):
		var b := buggies[i]
		if b.state=="escape":
			b.age += delta
			b.yaw -= delta*minf(1.65,maxf(0.,3.15-b.age*1.5))
			b.speed = move_toward(b.speed,14.,delta*5.)
			b.pos += Vector3.FORWARD.rotated(Vector3.UP,b.yaw)*b.speed*delta
			b.pos.y = Ground.height(b.pos.x,b.pos.z)
			b.node.position = b.pos
			b.node.rotation.y = b.yaw
			for wheel in b.wheels: wheel.rotation.x -= b.speed*delta/.51
			if b.age>10. or b.pos.distance_squared_to(marge.position)>165.*165.:
				b.node.queue_free()
				buggies.remove_at(i)
			continue
		if b.state=="wreck":
			if b.has("wreck_body"):
				b.pos = b.node.global_position
				b.speed = b.wreck_body.linear_velocity.length()
				b.age += delta
			continue
		_step(b, delta)


func _step(b: Dictionary, delta: float) -> void:
	if b.state=="wreck": return
	var pos: Vector3 = b["pos"]
	var yaw: float = b["yaw"]
	var speed: float = b["speed"]
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var rt := Vector3(cos(yaw), 0.0, -sin(yaw))
	var state: String = b["state"]
	var steer_to := 0.0
	var want := speed
	b.limp = maxf(0.,b.limp-delta)

	# They won't cross: the line is a few metres short of the torn edge.
	var stop_z := Seam.z_at(pos.x) + Seam.RAGGED + 6.0
	if state != "wreck" and state != "brake" and pos.z - stop_z < speed * speed / (2.0 * BRAKE_DECEL) + 2.0:
		state = "brake"

	match state:
		"chase", "ram":
			var slot: Array = b["slot"]
			var side: float = slot[0]
			var back: float = slot[1]
			var lead := (pos-marge.position).dot(marge.forward())
			var committed := false
			if recalled or disarray>0.:
				back = maxf(back,18.)
			elif b.get("screen",0.)>0. and state=="chase":
				b.screen -= delta
				side = signf(side)*3.8
				back = -4. if back<0. else 3.5
			elif pincer>0. and state=="chase":
				if back<0.:
					side = signf(side)*2.38
					back = -34.
				elif back==5.:
					side = signf(side)*3.58
					back = 1.
			if state == "ram":
				b.ram -= delta
				b.urgency = clampf((WINDUP+CHARGE-b.ram)/WINDUP,0.,1.)
				if b.ram <= 0.:
					state = "chase"
				elif b.ram <= CHARGE:
					committed = true
					match b.zone:
						"REAR": side = 0.; back = 2.
						"FRONT":
							side = 0.
							# Cross the lane ahead of the bumper before braking.
							back = -8. if absf((pos-marge.position).dot(marge.right()))>2.6 else -2.
						"LEFT","RIGHT":
							side = -1.55 if b.zone=="LEFT" else 1.55
							back = 1.
			var target: Vector3 = marge.position + marge.right() * side - marge.forward() * back
			if b.has("assist") and not committed and pincer<=0. and not recalled:
				target = b.assist.pos+marge.right()*3.6
			var to := target - pos
			var pursuit := to + marge.forward()*maxf(0.,maxf(speed,marge.speed)*.43-to.dot(marge.forward()))
			steer_to = clampf(atan2(pursuit.dot(rt), maxf(pursuit.dot(fwd), 2.0)) * 2.0, -1.0, 1.0)
			var gap := to.dot(marge.forward())
			var limit := 16. if b.engine else (29. if b.kind==2 else TOP)
			want = clampf(marge.speed + gap * 0.9, 0.0, limit)
			if b.has("axle"): want *= .68
			if b.limp>0.: want *= .45
			if b==tethered and "coil" in weapon_mods: want = 0.
			if b.retreat>0.:
				b.retreat = maxf(0.,b.retreat-delta)
				want = marge.speed*.37
			elif b.retreated and not b.returned and gap<5. and b.limp<=0.:
				b.returned = true
				if radio_cool<=0. and not b.get("rook",false):
					chatter.emit(CALLS[b.kind][0],CALLS[b.kind][2])
					radio_cool = 4.
			if committed and _touching_marge(pos):
				var lateral := (pos-marge.position).dot(marge.right())
				var zone := "RIGHT" if lateral>0. else "LEFT"
				if lead>5.: zone = "FRONT"
				elif lead< -7.4: zone = "REAR"
				var contact := marge.to_global(Vector3(clampf(lateral,-1.48,1.48),1.38,clampf(-lead,-5.25,7.38)))
				physics.dent_truck(contact,13.+absf(speed-marge.speed)*.3)
				physics.dent_car(b.node,contact,15.)
				marge.take_ram(zone,RAM_DAMAGE)
				hull_strike.emit(zone)
				impact_at.emit(pos + Vector3.UP*1.25)
				rammed.emit(RAM_DAMAGE)
				b["roll"] = 0.3
				state = "chase"
				speed = maxf(0.,marge.speed + (4. if lead>0. else -4.))
				# Break away into the original lane instead of teleporting sideways.
				steer_to = signf(slot[0])
				want = speed
		"brake":
			want = 0.0
			b["spin"] = lerpf(float(b["spin"]), 0.9 * signf(float(b["slot"][0]) + 0.01), 1.0 - exp(-2.0 * delta))
		"wreck":
			want = 0.0
			yaw += float(b["spin"]) * delta
			b["spin"] = float(b["spin"]) * exp(-1.2 * delta)

	if want > speed:
		speed = minf(speed + ACCEL * delta, want)
	else:
		speed = maxf(speed - (BRAKE_DECEL if state == "brake" else 8.0) * delta, want)
	var steer: float = move_toward(float(b["steer"]), steer_to * lerpf(0.55, 0.16, clampf(speed / TOP, 0.0, 1.0)), 2.5 * delta)
	b["steer"] = steer
	if state != "wreck":
		yaw -= speed * tan(steer) / WHEELBASE * delta
	fwd = Vector3(-sin(yaw), 0.0, -cos(yaw))
	pos += fwd * speed * delta

	# Solid things wreck them; Marge shoves them aside.
	if state != "wreck" and solids != null:
		for s in solids.query(pos.x, pos.z, 1.3):
			var d := Vector2(pos.x - s.x, pos.z - s.y)
			if d.length() < s.z + 1.3:
				if speed > 9.0 and not b.get("rook",false):
					b["spin"] = 3.0
					physics.buildings.strike(pos+Vector3.UP,Vector3(-sin(b.yaw),0,-cos(b.yaw))*speed,speed*speed*490.)
					_wreck(b)
					return
				pos.x = s.x + d.normalized().x * (s.z + 1.3)
				pos.z = s.y + d.normalized().y * (s.z + 1.3)
				speed *= 0.3
	if state != "wreck":
		for fp in MargeScript.FOOTPRINT:
			var c: Vector3 = marge.position + marge.forward() * float(fp[0])
			var d := Vector2(pos.x - c.x, pos.z - c.z)
			var reach: float = float(fp[1]) + 1.2
			if d.length() < reach and d.length() > 0.01:
				pos.x = c.x + d.normalized().x * reach
				pos.z = c.z + d.normalized().y * reach

	pos.y = Ground.height(pos.x, pos.z)
	b["pos"] = pos
	b["yaw"] = yaw
	b["speed"] = speed
	b["state"] = state if b["state"] != "wreck" else "wreck"
	var hf := Ground.height(pos.x + fwd.x * 1.3, pos.z + fwd.z * 1.3)
	var hb := Ground.height(pos.x - fwd.x * 1.3, pos.z - fwd.z * 1.3)
	var roll: float = float(b["roll"]) * exp(-4.0 * delta)
	b["roll"] = roll
	var node: Node3D = b["node"]
	var bounce := sin(_clock * 13.0 + float(b["slot"][0])) * 0.05 * minf(speed / 15.0, 1.0)
	node.global_transform = Transform3D(
			Basis(Vector3.UP, yaw + float(b["spin"]) * (0.0 if state == "wreck" else 1.0)) * Basis(Vector3.RIGHT, atan2(hf - hb, 2.6)) * Basis(Vector3.BACK, sin(_clock * 30.0) * roll - float(b.get("axle",0.))*.126),
			pos + Vector3(0.0, bounce, 0.0))
	for w: Node3D in b["wheels"]:
		w.rotation.x -= speed * delta / float(w.get_meta("radius"))
	var dust: CPUParticles3D = node.get_node("Dust")
	dust.emitting = speed > 2.0


func _touching_marge(p: Vector3) -> bool:
	for fp in MargeScript.FOOTPRINT:
		var c: Vector3 = marge.position + marge.forward() * float(fp[0])
		if Vector2(p.x - c.x, p.z - c.z).length() < float(fp[1]) + 1.5:
			return true
	return false


func _wreck(b: Dictionary) -> void:
	if b.state=="wreck": return
	if b.speed>22.: b.overturn = true
	if raid.source == b: raid.release_line(marge)
	b["state"] = "wreck"
	if not b.wheels.is_empty():
		var loose: Node3D = b.wheels.pop_back()
		_throw_part(loose,signf(loose.position.x),b.speed)
	if b.smoke: b.smoke.queue_free()
	if absf(float(b["spin"])) < 1.0:
		b["spin"] = 2.6 * (1.0 if randf() < 0.5 else -1.0)
	var node: Node3D = b["node"]
	var smoke := Threats.make_puffs(Threats.SMOKE, 1.35, 4.2, 2.1, 36)
	smoke.position = Vector3(0.0, 1.0, 0.0)
	node.add_child(smoke)
	var fire := Threats.make_puffs(Threats.FIRE, 1.0, 2.5, 0.6, 20, true)
	fire.position = Vector3(0.0, 0.8, 0.0)
	node.add_child(fire)
	node.get_node("Dust").emitting = false
	physics.wreck(b)
	destroyed_at.emit(b.pos)
	wrecked.emit(alive())


# The rammer has a split plough, the catcher a forked boom, the scout a high sail.
func _add_picker_kit(body: Node3D, kind: int) -> void:
	body.add_child(preload("res://assets/models/picker_cage.glb").instantiate())
	var crimson: Color = [Color("a5321f"), Color("22777b"), Color("dd8529")][kind]
	var black := Color("211a29")
	var ivory := Color("ffdf9c")
	for side in [-1.0,1.0]:
		var s := float(side)
		var st := MeshKit.begin()
		MeshKit.limb(st,Vector3(s*.91,1.41,.51),Vector3(s*.91,1.98,.51),.185,.185,9,crimson)
		MeshKit.limb(st,Vector3(s*.91,1.62,.51),Vector3(s*.91,1.73,.51),.19,.19,9,ivory)
		var joint := Vector3(.82*s,1.0,-1.72)
		var top := Vector3(1.37*s,1.5,-1.23)
		MeshKit.beam(st,joint,top,.19,crimson)
		MeshKit.beam(st,top,Vector3(.64*s,1.36,-.3),.17,black)
		MeshKit.cylinder(st,Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(.62*s,1.12,-1.84)),.21,.16,.19,9,black,ivory)
		match kind:
			0:
				var blade := Transform3D(Basis(Vector3.UP,s*.37)*Basis(Vector3.RIGHT,.25),Vector3(.63*s,.83,-2.32))
				MeshKit.box(st,blade,Vector3(1.4,.83,.14),crimson)
				MeshKit.beam(st,blade*Vector3(-.65,.35,-.1),blade*Vector3(.65,.35,-.1),.11,ivory)
				MeshKit.limb(st,blade*Vector3(s*.57,.06,0),Vector3(1.45*s,1.8,-2.52),.24,.015,5,ivory)
			1:
				var base := Vector3(.62*s,1.12,1.2)
				var elbow := Vector3(1.66*s,3.28,.18)
				var tip := Vector3(1.38*s,3.86,-.87)
				MeshKit.beam(st,base,elbow,.21,crimson)
				MeshKit.beam(st,elbow,tip,.17,ivory)
				MeshKit.limb(st,tip,tip+Vector3(-s*.4,-.56,-.12),.16,.02,5,black)
			2:
				var mast := Vector3(.3*s,3.7,.91)
				var edge := Vector3(1.56*s,2.03,.1)
				MeshKit.beam(st,mast,edge,.11,ivory)
				for face in [Vector3.FORWARD,Vector3.BACK]:
					MeshKit.tri(st,mast,edge,Vector3(.14*s,2.23,.34),crimson,face)
		var joint_root := Node3D.new()
		joint_root.name = "LeftKit" if s<0 else "RightKit"
		body.add_child(joint_root)
		joint_root.position = Vector3(s,1.24,-.36)
		var m := MeshInstance3D.new()
		m.mesh = MeshKit.finish(st)
		m.position = -joint_root.position
		joint_root.add_child(m)


var debris: Array[RigidBody3D] = []


func _throw_part(part:Node3D,side:float,speed:float) -> void:
	if not part or part.get_parent() is RigidBody3D: return
	debris.append(physics.detach(part,side,speed))
