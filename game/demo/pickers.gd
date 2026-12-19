extends Node3D
## The Picker raiders: spiked dune buggies that run Marge down in Sunbleach.
##
## Each buggy holds a slot beside or behind her, closes in, and every few
## seconds one of them swings in to ram. Two harpoon hits wreck a buggy; so
## does running it into something solid. None of them will cross the Seam:
## they need glare fuel, which only burns in Sunbleach, so they brake hard at
## the pink and sit there (docs/lore/world.md, "grain-locked fuel").
##
## Buggies drive like Marge does (bicycle model on the terrain's height), only
## lighter, quicker and twitchier.

signal side_hit(right: bool)
signal rammed(damage: float)
signal wrecked(count_left: int)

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
const RAM_DAMAGE := 9.0
## Where buggies like to sit, in Marge's frame: [metres right, metres behind].
const SLOTS := [[-3.6, 9.0], [3.8, 12.0], [0.4, 17.0], [-4.2, 22.0], [4.4, 26.0]]

var marge: MargeScript
var solids: SolidGrid
var buggies: Array[Dictionary] = []
var player_wreck := false
var _seed := 11
var _ram_timer := 5.0
var _clock := 0.0


## Bring `count` buggies in from behind, `back` metres back down the road.
func spawn_wave(count: int, back: float) -> void:
	for i in count:
		var slot: Array = SLOTS[buggies.size() % SLOTS.size()]
		var node := Threats.buggy(_seed)
		_add_picker_kit(node.get_node("Body"), _seed % 3)
		_seed += 1
		add_child(node)
		var z: float = marge.position.z + back + i * 7.0
		var lane: float = slot[0] * 0.6
		var p := Route.point(z) + Route.right(z) * lane
		var f := Route.forward(z)
		var wheels: Array[Node3D] = []
		for c in node.get_children():
			if c.has_meta("radius"):
				wheels.append(c)
		buggies.append({
			"node": node, "pos": p, "yaw": atan2(-f.x, -f.z), "speed": maxf(marge.speed + 6.0, 14.0),
			"steer": 0.0, "hp": 2, "state": "chase", "slot": slot, "ram": 0.0, "spin": 0.0,
			"wheels": wheels, "roll": 0.0, "smoke": null,
		})
	_ram_timer = 3.5


func alive() -> int:
	var n := 0
	for b in buggies:
		if b["state"] == "chase" or b["state"] == "ram":
			n += 1
	return n


func clear() -> void:
	for b in buggies:
		(b["node"] as Node).queue_free()
	buggies.clear()


## A harpoon reaching `p`: does it hit a buggy? Returns true if it did.
func harpoon_hit(p: Vector3) -> bool:
	for b in buggies:
		if b["state"] == "wreck":
			continue
		var c: Vector3 = Vector3(b["pos"]) + Vector3(0.0, 0.9, 0.0)
		if c.distance_to(p) < HIT_RADIUS:
			b["hp"] = int(b["hp"]) - 1
			b["speed"] = float(b["speed"]) * 0.7
			b["roll"] = 0.25
			if int(b["hp"]) <= 0:
				player_wreck = true
				_wreck(b)
				player_wreck = false
			return true
	return false


func _physics_process(delta: float) -> void:
	if marge == null:
		return
	_clock += delta
	_ram_timer -= delta
	if _ram_timer <= 0.0:
		_ram_timer = randf_range(3.5, 6.5)
		var chasing: Array[Dictionary] = []
		for b in buggies:
			if b["state"] == "chase":
				chasing.append(b)
		if not chasing.is_empty():
			var b: Dictionary = chasing[randi() % chasing.size()]
			b["state"] = "ram"
			b["ram"] = 3.0
	for b in buggies:
		_step(b, delta)


func _step(b: Dictionary, delta: float) -> void:
	var pos: Vector3 = b["pos"]
	var yaw: float = b["yaw"]
	var speed: float = b["speed"]
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var rt := Vector3(cos(yaw), 0.0, -sin(yaw))
	var state: String = b["state"]
	var steer_to := 0.0
	var want := speed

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
			want = clampf(marge.speed + gap * 0.9, 0.0, TOP)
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
				if speed > 9.0:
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
	b["state"] = "wreck"
	if absf(float(b["spin"])) < 1.0:
		b["spin"] = 2.6 * (1.0 if randf() < 0.5 else -1.0)
	var node: Node3D = b["node"]
	var smoke := Threats.make_puffs(Threats.SMOKE, 2.2, 5.0, 2.6, 60)
	smoke.position = Vector3(0.0, 1.0, 0.0)
	node.add_child(smoke)
	var fire := Threats.make_puffs(Threats.FIRE, 1.0, 2.5, 0.6, 20, true)
	fire.position = Vector3(0.0, 0.8, 0.0)
	node.add_child(fire)
	wrecked.emit(alive())


# The rammer has a split plough, the catcher a forked boom, the scout a high sail.
func _add_picker_kit(body: Node3D, kind: int) -> void:
	body.add_child(preload("res://assets/models/picker_cage.glb").instantiate())
	var st := MeshKit.begin()
	var crimson := Color("9a3021")
	var black := Color("211a29")
	var ivory := Color("ffdf9c")
	for side in [-1.0,1.0]:
		var s := float(side)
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
	var m := MeshInstance3D.new()
	m.mesh = MeshKit.finish(st)
	body.add_child(m)
