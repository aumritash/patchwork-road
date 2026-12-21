extends Node3D
## June's harpoon gun on Marge's roof. You aim with the view; harpoons fly
## fast with a little drop, carry Marge's own speed, and stick where they land.

signal fired
signal latched

const MeshKit := preload("res://game/world/mesh_kit.gd")
const Ground := preload("res://game/demo/ground.gd")
const MargeScript := preload("res://game/demo/marge.gd")
const PickerScript := preload("res://game/demo/pickers.gd")

const SPEED := 57.0
const DROP := 5.0
const RELOAD := 0.75
## The barrel's tip, in the turret's frame.
const TIP := Vector3(0.0, 0.86, -2.45)

var marge: MargeScript
var pickers: PickerScript
signal hit
signal pierced(at: Vector3)
var breakables: Node
var paired := false
var _paired_next := false
var improved := false
var _cooldown := 0.0
var _latched := true
var _shots: Array[Dictionary] = []
var _mesh: ArrayMesh
var _flare: ArrayMesh


func _ready() -> void:
	var st := MeshKit.begin()
	MeshKit.limb(st,Vector3(0,0,.88),Vector3(0,0,-.72),.048,.064,8,Color("914626"))
	MeshKit.limb(st,Vector3(0,0,-.62),Vector3(0,0,-1.06),.145,.002,6,Color("d8c4a5"))
	for s in [-1,1]:
		MeshKit.limb(st,Vector3(0,0,-.88),Vector3(.22*s,0,-.48),.074,.008,5,Color("493334"))
	_mesh = MeshKit.finish(st)
	st = MeshKit.begin()
	for a in [0., PI*.5]:
		MeshKit.box(st,Transform3D(Basis(Vector3.BACK,a),Vector3(0,0,.67)),Vector3(.52,.061,.42),Color("ffb224"))
	MeshKit.limb(st,Vector3(0,0,.94),Vector3(0,0,.82),.123,.118,8,Color("fffac7"))
	MeshKit.limb(st,Vector3(0,0,.92),Vector3(0,0,3.8),.092,.005,6,Color("fff2a1"))
	_flare = MeshKit.finish(st,MeshKit.glow())


func reload_time() -> float:
	return RELOAD * (0.65 if improved else 1.0) * (1.36 if marge and marge.broken.has("gun") else 1.)


func ready_to_fire() -> bool:
	return _cooldown <= 0.0


## Fire along `view` (the gunner's eye). Returns false while reloading.
func fire(view: Transform3D) -> bool:
	if _cooldown > 0.0:
		return false
	_cooldown = reload_time()
	_latched = false
	var turret_xf: Transform3D = marge.turret.global_transform
	var start := turret_xf * ((marge.turret.get_node("TurretMesh") as Node3D).transform * TIP)
	# Converge at the distance of the buggy under the sight. The previous
	# fixed 32 m zero sent close shots below the point the player selected.
	var range_m := 32.
	if pickers:
		for b in pickers.buggies:
			if b.state not in ["ram","chase"]: continue
			var rel: Vector3 = b.pos+Vector3.UP*1.25-view.origin
			var depth := -rel.dot(view.basis.z)
			if depth>3. and depth<range_m and rel.slide(view.basis.z).length()<2.35:
				range_m = depth
	var aim := view.origin - view.basis.z * range_m
	var vel := (aim - start).normalized() * SPEED + marge.forward() * marge.speed
	_bolt(start,vel,false)
	if paired:
		_paired_next = not _paired_next
		if _paired_next:
			var aux := start+view.basis.x*.44
			_bolt(aux,(aim-aux).normalized()*SPEED+marge.forward()*marge.speed,true)
	fired.emit()
	return true

func _bolt(start:Vector3,vel:Vector3,small:bool) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _mesh
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	var tracer := MeshInstance3D.new()
	tracer.mesh = _flare
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(tracer)
	tracer.scale.z = .24
	_shots.append({"node": m, "pos": start, "vel": vel, "life": 2.5, "stuck": false})
	_place(m, start, vel)
	if small: m.scale *= .66


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	if not _latched and _cooldown <= .13:
		_latched = true
		latched.emit()
	for i in range(_shots.size() - 1, -1, -1):
		var s: Dictionary = _shots[i]
		s["life"] = float(s["life"]) - delta
		var node: MeshInstance3D = s["node"]
		if float(s["life"]) <= 0.0:
			node.queue_free()
			_shots.remove_at(i)
			continue
		if s["stuck"]:
			continue
		var tracer := node.get_child(0) as MeshInstance3D
		tracer.scale.z = minf(1.52,tracer.scale.z+delta*11.)
		tracer.rotation.z += delta*10.
		var size := clampf((2.5-float(s.life))*3.3,1.,1.8)
		tracer.scale.x = size
		tracer.scale.y = size
		var p0: Vector3 = s["pos"]
		var vel: Vector3 = Vector3(s["vel"]) + Vector3.DOWN * DROP * delta
		var p1 := p0 + vel * delta
		s["vel"] = vel
		s["pos"] = p1
		if pickers != null and (pickers.harpoon_hit(p0.lerp(p1, 0.5)) or pickers.harpoon_hit(p1)):
			pierced.emit(p1)
			hit.emit()
			_sparks(p1,-vel.normalized())
			var body := pickers.struck_body
			if is_instance_valid(body):
				# The collision sphere surrounds the cage. Sink the tip into the near panel.
				var center := body.global_position+Vector3.UP*1.05
				_place(node,center-vel.normalized()*1.8,vel)
				tracer.queue_free()
				node.reparent(body)
				get_tree().create_timer(4.,false).timeout.connect(node.queue_free)
			else:
				node.queue_free()
			_shots.remove_at(i)
			continue
		if breakables and breakables.shoot(p0,p1):
			hit.emit()
			node.queue_free()
			_shots.remove_at(i)
			continue
		if p1.y < Ground.height(p1.x, p1.z):
			if breakables: breakables.game.impacts.soil.dig(p1,.86,.14)
			tracer.queue_free()
			s["stuck"] = true
			s["life"] = 6.0
		_place(node, p1, vel)


func _sparks(at: Vector3, direction: Vector3) -> void:
	var burst := preload("res://game/world/threats.gd").make_puffs(Color("ffe896"),.113,14.,.32,18,true)
	burst.emitting = false
	burst.preprocess = 0.
	burst.one_shot = true
	burst.explosiveness = 1.
	burst.direction = direction
	burst.spread = 84.
	burst.gravity = Vector3.DOWN*18.
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(burst)
	burst.global_position = at
	burst.finished.connect(burst.queue_free)
	burst.emitting = true


func _place(node: Node3D, p: Vector3, vel: Vector3) -> void:
	var up := Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT
	node.global_transform = Transform3D(Basis.looking_at(vel, up), p)
