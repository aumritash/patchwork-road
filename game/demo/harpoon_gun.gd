extends Node3D
## June's harpoon gun on Marge's roof. You aim with the view; harpoons fly
## fast with a little drop, carry Marge's own speed, and stick where they land.

signal fired
signal latched

const MeshKit := preload("res://game/world/mesh_kit.gd")
const Ground := preload("res://game/demo/ground.gd")
const MargeScript := preload("res://game/demo/marge.gd")
const PickerScript := preload("res://game/demo/pickers.gd")

const SPEED := 95.0
const DROP := 5.0
const RELOAD := 0.75
## The barrel's tip, in the turret's frame.
const TIP := Vector3(0.0, 0.86, -2.45)

var marge: MargeScript
var pickers: PickerScript
signal hit
var breakables: Node
var improved := false
var _cooldown := 0.0
var _latched := true
var _shots: Array[Dictionary] = []
var _mesh: ArrayMesh


func _ready() -> void:
	var st := MeshKit.begin()
	MeshKit.beam(st, Vector3(0, 0, 0.7), Vector3(0, 0, -0.6), 0.06, Color("3b3433"))
	MeshKit.cylinder(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.6)), 0.09, 0.0, 0.35, 5, Color("b8322a"))
	for a in [0.0, PI * 0.5]:
		MeshKit.box(st, Transform3D(Basis(Vector3.BACK, a), Vector3(0, 0, 0.6)), Vector3(0.28, 0.02, 0.22), Color("f2c230"))
	_mesh = MeshKit.finish(st)


func reload_time() -> float:
	return RELOAD * (0.65 if improved else 1.0)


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
	var aim := view.origin - view.basis.z * 90.0
	var vel := (aim - start).normalized() * SPEED + marge.forward() * marge.speed
	var m := MeshInstance3D.new()
	m.mesh = _mesh
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	_shots.append({"node": m, "pos": start, "vel": vel, "life": 2.5, "stuck": false})
	_place(m, start, vel)
	fired.emit()
	return true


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
		var p0: Vector3 = s["pos"]
		var vel: Vector3 = Vector3(s["vel"]) + Vector3.DOWN * DROP * delta
		var p1 := p0 + vel * delta
		s["vel"] = vel
		s["pos"] = p1
		if pickers != null and (pickers.harpoon_hit(p0.lerp(p1, 0.5)) or pickers.harpoon_hit(p1)):
			hit.emit()
			node.queue_free()
			_shots.remove_at(i)
			continue
		if breakables and breakables.shoot(p0,p1):
			hit.emit()
			node.queue_free()
			_shots.remove_at(i)
			continue
		if p1.y < Ground.height(p1.x, p1.z):
			s["stuck"] = true
			s["life"] = 6.0
		_place(node, p1, vel)


func _place(node: Node3D, p: Vector3, vel: Vector3) -> void:
	var up := Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT
	node.global_transform = Transform3D(Basis.looking_at(vel, up), p)
