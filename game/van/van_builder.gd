extends RefCounted
## Builds Old Marge, the player's camper van, entirely from code.
## Her body is patched with mismatched panels: she has been fixed up with
## parts scavenged from different Patches. Upgrade modules will bolt onto
## the same frame later.
##
## Node layout (local forward is -Z, ground at y = 0):
##   OldMarge (Node3D)
##     Body (MeshInstance3D)   bobs on the suspension
##     Wheel_FL/FR/RL/RR      spin around local X

const MeshKit := preload("res://game/world/mesh_kit.gd")

const WIDTH := 2.0
const WHEEL_R := 0.46
const WHEEL_W := 0.34
const WHEEL_X := 0.9
const WHEEL_U := 1.55

const ORANGE := Color("d9622b")
const CREAM := Color("f1e4c4")
const TEAL := Color("2f8f8a")
const MUSTARD := Color("e0b13a")
const RUST := Color("8a3b1c")
const GLASS := Color("22313f")
const GLASS_HI := Color("5d7d96")
const CHROME := Color("c9c2b5")
const IRON := Color("3b3433")
const TYRE := Color("24211f")
const JERRY := Color("b8322a")
const CRATE := Color("a07440")
const LAMP := Color("fff1b8")


static func build() -> Node3D:
	var van := Node3D.new()
	van.name = "OldMarge"
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _body_mesh()
	van.add_child(body)
	var wheel_mesh := _wheel_mesh()
	for w in [["FL", -1, 1], ["FR", 1, 1], ["RL", -1, -1], ["RR", 1, -1]]:
		var wheel := MeshInstance3D.new()
		wheel.name = "Wheel_" + w[0]
		wheel.mesh = wheel_mesh
		wheel.position = Vector3(w[1] * WHEEL_X, WHEEL_R, -w[2] * WHEEL_U)
		van.add_child(wheel)
	return van


## Point on the van from (forward, up, right) in metres.
static func _p(u: float, v: float, x: float = 0.0) -> Vector3:
	return Vector3(x, v, -u)


static func _at(u: float, v: float, x: float = 0.0, basis := Basis()) -> Transform3D:
	return Transform3D(basis, _p(u, v, x))


static func _body_mesh() -> ArrayMesh:
	var st := MeshKit.begin()
	var o := Transform3D()
	# Two-tone shell: orange below the belt line, cream above.
	MeshKit.extrude(st, o, PackedVector2Array([
			Vector2(-2.45, 0.58), Vector2(2.3, 0.58), Vector2(2.45, 0.75),
			Vector2(2.45, 1.45), Vector2(-2.45, 1.45)]), WIDTH, ORANGE)
	MeshKit.extrude(st, o, PackedVector2Array([
			Vector2(-2.45, 1.45), Vector2(2.45, 1.45), Vector2(2.28, 2.32),
			Vector2(2.0, 2.5), Vector2(-2.3, 2.5), Vector2(-2.45, 2.36)]), WIDTH, CREAM)
	# Belt-line trim.
	MeshKit.box(st, _at(0.0, 1.45), Vector3(WIDTH + 0.04, 0.08, 4.92), CHROME)

	# Mismatched patch panels.
	MeshKit.box(st, _at(0.45, 1.0, -1.01), Vector3(0.04, 0.8, 1.25), TEAL)
	MeshKit.box(st, _at(-1.5, 1.05, 1.01), Vector3(0.04, 0.7, 1.4), MUSTARD)
	MeshKit.box(st, _at(1.9, 1.9, 1.01), Vector3(0.04, 0.5, 0.5), TEAL)
	# Rust spots.
	for r in [[-1.9, 0.75, -1, 0.35], [1.2, 0.7, -1, 0.25], [0.3, 0.72, 1, 0.4], [-0.7, 1.25, 1, 0.2]]:
		MeshKit.box(st, _at(r[0], r[1], r[2] * 1.012), Vector3(0.03, r[3] * 0.6, r[3]), RUST)

	# Windows.
	var slant := atan2(0.17, 0.87)
	MeshKit.box(st, _at(2.38, 1.9, 0.0, Basis(Vector3.RIGHT, slant)), Vector3(1.72, 0.74, 0.04), GLASS)
	MeshKit.box(st, _at(2.39, 2.08, 0.35, Basis(Vector3.RIGHT, slant)), Vector3(0.25, 0.3, 0.045), GLASS_HI)
	for s in [-1.0, 1.0]:
		MeshKit.box(st, _at(1.75, 1.95, s * 1.005), Vector3(0.03, 0.62, 0.8), GLASS)
		MeshKit.box(st, _at(0.55, 2.0, s * 1.005), Vector3(0.03, 0.55, 1.1), GLASS)
		MeshKit.box(st, _at(-0.95, 2.0, s * 1.005), Vector3(0.03, 0.55, 1.2), GLASS)
		MeshKit.box(st, _at(-2.0, 2.0, s * 1.005), Vector3(0.03, 0.55, 0.5), GLASS)
	MeshKit.box(st, _at(-2.46, 1.95), Vector3(1.4, 0.55, 0.03), GLASS)

	# Nose: grille, round headlights, bumpers, bull bar.
	MeshKit.box(st, _at(2.46, 0.98), Vector3(0.9, 0.3, 0.04), IRON)
	for s in [-1.0, 1.0]:
		var lamp := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), _p(2.45, 1.02, s * 0.68))
		MeshKit.cylinder(st, lamp, 0.2, 0.2, 0.06, 10, CHROME)
		MeshKit.cylinder(st, lamp * Transform3D(Basis(), Vector3(0, 0.04, 0)), 0.15, 0.15, 0.04, 10, LAMP)
	MeshKit.box(st, _at(2.55, 0.66), Vector3(WIDTH + 0.1, 0.18, 0.16), CHROME)
	MeshKit.box(st, _at(-2.53, 0.66), Vector3(WIDTH + 0.1, 0.18, 0.14), CHROME)
	for s in [-1.0, 1.0]:
		MeshKit.beam(st, _p(2.66, 0.6, s * 0.55), _p(2.7, 1.38, s * 0.55), 0.09, IRON)
	MeshKit.beam(st, _p(2.7, 1.34, -0.62), _p(2.7, 1.34, 0.62), 0.09, IRON)
	MeshKit.beam(st, _p(2.68, 0.98, -0.62), _p(2.68, 0.98, 0.62), 0.09, IRON)

	# Underside shadow and mudflaps.
	MeshKit.box(st, _at(0.0, 0.5), Vector3(WIDTH - 0.3, 0.16, 4.6), TYRE)
	for s in [-1.0, 1.0]:
		MeshKit.box(st, _at(-2.1, 0.45, s * 0.9), Vector3(0.3, 0.4, 0.04), TYRE)

	# Roof rack and cargo.
	for s in [-1.0, 1.0]:
		MeshKit.beam(st, _p(-2.2, 2.66, s * 0.88), _p(1.7, 2.66, s * 0.88), 0.07, IRON)
		for u in [-2.1, 1.6]:
			MeshKit.beam(st, _p(u, 2.5, s * 0.88), _p(u, 2.68, s * 0.88), 0.07, IRON)
	for u in [-1.5, -0.4, 0.7]:
		MeshKit.beam(st, _p(u, 2.66, -0.88), _p(u, 2.66, 0.88), 0.07, IRON)
	MeshKit.box(st, _at(1.25, 2.95, -0.35), Vector3(0.22, 0.52, 0.38), JERRY)
	MeshKit.box(st, _at(1.25, 2.95, 0.0), Vector3(0.22, 0.52, 0.38), JERRY)
	MeshKit.box(st, _at(1.25, 2.95, 0.38), Vector3(0.22, 0.52, 0.38), Color("2f6e3b"))
	MeshKit.cylinder(st, _at(0.15, 2.68), 0.45, 0.45, 0.24, 10, TYRE)
	MeshKit.cylinder(st, _at(0.15, 2.69), 0.22, 0.22, 0.24, 8, CHROME)
	MeshKit.box(st, _at(-0.95, 2.98, 0.1, Basis(Vector3.UP, 0.15)), Vector3(1.0, 0.6, 0.8), CRATE)
	MeshKit.cylinder(st, Transform3D(Basis(Vector3.BACK, PI * 0.5), _p(-1.85, 2.9, 0.85)), 0.22, 0.22, 1.7, 8, TEAL)

	# The Echo radio antenna: June's old rig, the van's most important part.
	var mast_base := _p(-2.2, 2.5, -0.82)
	var mast_top := _p(-2.35, 5.0, -0.95)
	MeshKit.beam(st, mast_base, mast_top, 0.05, IRON)
	MeshKit.box(st, Transform3D(Basis(), mast_top), Vector3(0.16, 0.16, 0.16), Color("ff3b30"))
	MeshKit.beam(st, mast_base.lerp(mast_top, 0.75), mast_base.lerp(mast_top, 0.75) + Vector3(0.0, -0.18, 0.62), 0.04, IRON)
	var flag_root := mast_base.lerp(mast_top, 0.9)
	MeshKit.tri(st, flag_root, flag_root + Vector3(0, -0.4, 0.06), flag_root + Vector3(0.05, -0.2, 0.7), MUSTARD, Vector3.LEFT)
	MeshKit.tri(st, flag_root, flag_root + Vector3(0, -0.4, 0.06), flag_root + Vector3(0.05, -0.2, 0.7), MUSTARD, Vector3.RIGHT)

	# Rear ladder.
	for s in [-1.0, 1.0]:
		MeshKit.beam(st, _p(-2.52, 0.85, s * 0.32 + 0.35), _p(-2.52, 2.55, s * 0.32 + 0.35), 0.06, IRON)
	for k in 5:
		var v := 1.0 + k * 0.34
		MeshKit.beam(st, _p(-2.52, v, 0.03), _p(-2.52, v, 0.67), 0.05, IRON)
	return MeshKit.finish(st)


static func _wheel_mesh() -> ArrayMesh:
	var st := MeshKit.begin()
	var axle := Basis(Vector3.BACK, PI * 0.5)
	MeshKit.cylinder(st, Transform3D(axle, Vector3(WHEEL_W * 0.5, 0, 0)), WHEEL_R, WHEEL_R, WHEEL_W, 12, TYRE)
	MeshKit.cylinder(st, Transform3D(axle, Vector3(WHEEL_W * 0.5 + 0.015, 0, 0)), 0.24, 0.24, WHEEL_W + 0.03, 8, CHROME)
	MeshKit.cylinder(st, Transform3D(axle, Vector3(WHEEL_W * 0.5 + 0.03, 0, 0)), 0.08, 0.08, WHEEL_W + 0.06, 6, IRON)
	return MeshKit.finish(st)
