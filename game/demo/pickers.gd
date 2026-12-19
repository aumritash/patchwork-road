extends Node3D
## The Picker raiders: spiked dune buggies that run Marge down in Sunbleach.
##
## Each buggy holds a slot beside or behind her, closes in, and every few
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
signal side_hit(right: bool)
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
const RAM_DAMAGE := 7.0
## Where buggies like to sit, in Marge's frame: [metres right, metres behind].
const SLOTS := [[-3.6, 9.0], [3.8, 12.0], [0.4, 17.0], [-4.1, 23.0], [4.2, 27.0]]

var marge: MargeScript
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


func disengage() -> void:
	raid.release_line(marge)
	for b in buggies:
		if b.state in ["ram","chase"]: b.state = "brake"


# Only the director's chase beat requests replacements. A new arrival never
# postpones an existing attack, even if the player keeps wrecking buggies.
func reinforce(delta: float) -> bool:
	if alive() >= SLOTS.size() or buggies.any(func(b): return b.state == "brake"):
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
		_add_picker_kit(node.get_node("Body"), _seed % 3)
		_seed += 1
		add_child(node)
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
			"steer": 0.0, "kind": (_seed-1)%3, "limp": 0., "retreat": 0., "retreated": false, "returned": false, "engine": false, "hp": HITS_TO_WRECK, "state": "chase", "slot": slot, "ram": 0.0, "spin": 0.0,
			"wheels": wheels, "roll": 0.0, "smoke": null, "age": 0.0,
		})


# Give the captain one of the five slots. Twin brass horns, a white prow
# and a crown of aerials make his car readable through the dust.
func lead_wave(back: float) -> void:
	_seed += posmod(1-_seed,3)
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
	raid.release_line(marge)
	attack_kind = 0
	for b in buggies:
		(b["node"] as Node).queue_free()
	buggies.clear()
	for f in debris: f.node.queue_free()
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
		if c.distance_to(p) < HIT_RADIUS:
			struck_body = b.node
			if raid.source == b: raid.release_line(marge)
			var point := Basis(Vector3.UP,-float(b.yaw))*(p-Vector3(b.pos))
			if absf(point.x)>.69 and point.y<1.18:
				var closest: Node3D
				for wheel in b.wheels:
					if not closest or wheel.global_position.distance_squared_to(p)<closest.global_position.distance_squared_to(p): closest = wheel
				if closest and not closest.has_meta("flat"):
					closest.scale *= Vector3(1.16,.73,.73)
					closest.set_meta("flat",true)
				b.limp = 2.6
				b.state = "chase"
				alert.emit("Tire punctured")
			elif point.z>.69 and absf(point.x)<.63 and point.y>1.1:
				b.engine = true
				alert.emit("Engine damaged")
			elif point.y>1.37 and absf(point.x)>.72:
				b.limp = 4.
				b.state = "chase"
				alert.emit("Fuel leak")
			b["hp"] = int(b["hp"]) - 1
			b["speed"] = float(b["speed"]) * 0.7
			b["roll"] = 0.25
			if b.hp==2 or b.hp==1:
				var side := -1. if point.x<0. else 1.
				var part: Node3D = b.node.get_node_or_null("Body/LeftKit" if side<0 else "Body/RightKit")
				if part: _throw_part(part,side,b.speed)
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
				captain_fled.emit()
			elif int(b["hp"]) <= 0:
				player_wreck = true
				_wreck(b)
				player_wreck = false
			return true
	return false


func _physics_process(delta: float) -> void:
	if marge == null:
		return
	_fragments(delta)
	_clock += delta
	radio_cool = maxf(0.,radio_cool-delta)
	_ram_timer -= delta
	if _ram_timer <= 0.0:
		_ram_timer = .45
		# Rotate through the roles. Skip an unavailable type instead of stalling.
		for turn in 3:
			var kind := (attack_kind+turn)%3
			var index := -1
			var oldest := INF
			for i in buggies.size():
				var b := buggies[i]
				if b.kind!=kind or b.state!="chase" or b.limp>0. or b.retreat>0.: continue
				if b.pos.distance_to(marge.position)<32. and b.get("last_attack",-1.)<oldest:
					index = i
					oldest = b.get("last_attack",-1.)
			if index<0: continue
			var attacker := buggies[index]
			attacker.last_attack = _clock
			if radio_cool<=0. and last_kind != kind and not attacker.get("rook",false):
				chatter.emit(CALLS[kind][0], CALLS[kind][1])
				last_kind = kind
				radio_cool = 4.
			if kind==0:
				attacker.state = "ram"
				attacker.ram = 4.1 if attacker.get("rook",false) else 3.4
				if attacker.get("rook",false): alert.emit("Rook is lining up a ram!")
			else:
				raid.launch(attacker,marge)
				alert.emit("Boarder! Shoot the rider or cable" if kind==2 else "Tow cable! Shoot the line to break free")
			attack_kind = (kind+1)%3
			_ram_timer = 4.55
			break
	if raid.advance(delta,marge):
		marge.damage(6.)
		rammed.emit(6.)
		alert.emit("Boarder tore off a hull plate")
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
		_step(b, delta)
		if b.state == "wreck":
			b.age += delta
			if b.age > 12. or b.pos.distance_squared_to(marge.position) > 180.*180.:
				b.node.queue_free()
				buggies.remove_at(i)


func _step(b: Dictionary, delta: float) -> void:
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
			if state == "ram":
				side = signf(side) * 2.2 if absf(side) > 0.5 else 2.2
				back = -1.0
				b["ram"] = float(b["ram"]) - delta
				if float(b["ram"]) <= 0.0:
					state = "chase"
			var target: Vector3 = marge.position + marge.right() * side - marge.forward() * back
			var to := target - pos
			steer_to = clampf(atan2(to.dot(rt), maxf(to.dot(fwd), 2.0)) * 2.0, -1.0, 1.0)
			var gap := to.dot(marge.forward())
			var limit := 19. if b.engine else (29. if b.kind==2 else TOP)
			want = clampf(marge.speed + gap * 0.9, 0.0, limit)
			if b.limp>0.: want *= .45
			if b.retreat>0.:
				b.retreat = maxf(0.,b.retreat-delta)
				want = marge.speed*.37
			elif b.retreated and not b.returned and gap<5. and b.limp<=0.:
				b.returned = true
				if radio_cool<=0. and not b.get("rook",false):
					chatter.emit(CALLS[b.kind][0],CALLS[b.kind][2])
					radio_cool = 4.
			if state == "ram" and _touching_marge(pos):
				marge.damage(RAM_DAMAGE)
				side_hit.emit((pos - marge.position).dot(marge.right()) > 0.0)
				rammed.emit(RAM_DAMAGE)
				b["roll"] = 0.3
				state = "chase"
				speed = marge.speed - 4.0
				pos += marge.right() * signf((pos - marge.position).dot(marge.right())) * 1.2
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
					state = "wreck"
					b["spin"] = 3.0
					_wreck(b)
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
			Basis(Vector3.UP, yaw + float(b["spin"]) * (0.0 if state == "wreck" else 1.0)) * Basis(Vector3.RIGHT, atan2(hf - hb, 2.6)) * Basis(Vector3.BACK, sin(_clock * 30.0) * roll),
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
	if raid.source == b: raid.release_line(marge)
	b["state"] = "wreck"
	if not b.wheels.is_empty():
		var loose: Node3D = b.wheels.pop_back()
		_throw_part(loose,signf(loose.position.x),b.speed)
	if b.smoke: b.smoke.queue_free()
	if absf(float(b["spin"])) < 1.0:
		b["spin"] = 2.6 * (1.0 if randf() < 0.5 else -1.0)
	var node: Node3D = b["node"]
	var smoke := Threats.make_puffs(Threats.SMOKE, 2.2, 5.0, 2.6, 60)
	smoke.position = Vector3(0.0, 1.0, 0.0)
	node.add_child(smoke)
	var fire := Threats.make_puffs(Threats.FIRE, 1.0, 2.5, 0.6, 20, true)
	fire.position = Vector3(0.0, 0.8, 0.0)
	node.add_child(fire)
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


var debris: Array[Dictionary] = []


func _throw_part(part: Node3D, side: float, speed: float) -> void:
	if not part: return
	var velocity := part.global_basis.orthonormalized()*Vector3(side*6.,6.8,-speed*.7)
	part.reparent(self)
	part.reset_physics_interpolation()
	if debris.size()>=14: debris.pop_front().node.queue_free()
	debris.append({"node":part,"v":velocity,"life":2.4,"spin":side*6.,"bounce":true})


func _fragments(dt: float) -> void:
	for i in range(debris.size()-1,-1,-1):
		var f := debris[i]
		var n: Node3D = f.node
		f.life -= dt
		if f.life<=0.:
			n.queue_free()
			debris.remove_at(i)
			continue
		f.v.y -= 16.*dt
		n.position += f.v*dt
		n.rotate_x(dt*7.)
		n.rotate_z(dt*f.spin)
		var floor_y := Ground.height(n.position.x,n.position.z)+.43
		if n.position.y<floor_y:
			n.position.y = floor_y
			f.v *= .61
			f.v.y = 3. if f.bounce else 0.
			f.bounce = false
		if f.life<.4: n.scale *= exp(-dt*8.)
