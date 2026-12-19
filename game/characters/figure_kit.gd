extends RefCounted
## Low-poly people and creatures built from code. Everyone in the Patches wears
## goggles, masks and hoods against dust, spores and cold, so faces never need
## to animate and silhouettes carry the identity (docs/GAME_PLAN.md §6.5).
##
## Figures face local -Z with their feet at the origin; about 1.85 m tall.

const MeshKit := preload("res://game/world/mesh_kit.gd")

const BOOT := Color("2a2220")
const LENS := Color("9fe7ff")


## Outfit for figure(). `hood`, `hat`, `mask`, `pads` and `pack` are optional looks.
static func outfit(coat: Color, pants: Color, skin: Color, accent: Color, extra := {}) -> Dictionary:
	var o := {"coat": coat, "pants": pants, "skin": skin, "accent": accent,
			"hood": false, "hat": false, "mask": false, "pads": false, "pack": false, "goggles": true}
	o.merge(extra, true)
	return o


## Joint positions for a named pose, in the figure's frame.
static func _pose(kind: String) -> Dictionary:
	var p := {
		"hip": Vector3(0, 0.95, 0), "lean": 0.0,
		"knee": [Vector3(-0.13, 0.5, -0.03), Vector3(0.13, 0.5, -0.03)],
		"foot": [Vector3(-0.16, 0.0, 0.0), Vector3(0.16, 0.0, 0.0)],
		"elbow": [Vector3(-0.31, 1.22, 0.03), Vector3(0.31, 1.22, 0.03)],
		"hand": [Vector3(-0.33, 0.95, -0.04), Vector3(0.33, 0.95, -0.04)],
		"prop": "",
	}
	match kind:
		"binoculars":
			p["elbow"] = [Vector3(-0.26, 1.42, -0.22), Vector3(0.26, 1.42, -0.22)]
			p["hand"] = [Vector3(-0.08, 1.66, -0.26), Vector3(0.08, 1.66, -0.26)]
			p["prop"] = "binoculars"
		"turret":
			p["lean"] = 0.18
			p["knee"] = [Vector3(-0.14, 0.5, -0.12), Vector3(0.14, 0.52, 0.08)]
			p["foot"] = [Vector3(-0.17, 0.0, -0.2), Vector3(0.17, 0.0, 0.22)]
			p["elbow"] = [Vector3(-0.3, 1.2, -0.3), Vector3(0.3, 1.2, -0.3)]
			p["hand"] = [Vector3(-0.22, 1.2, -0.58), Vector3(0.22, 1.2, -0.58)]
		"sit":
			p["hip"] = Vector3(0, 0.08, 0)
			p["knee"] = [Vector3(-0.14, 0.1, -0.44), Vector3(0.14, 0.1, -0.44)]
			p["foot"] = [Vector3(-0.16, -0.42, -0.52), Vector3(0.18, -0.38, -0.6)]
			p["elbow"] = [Vector3(-0.32, 0.38, -0.02), Vector3(0.32, 0.38, -0.02)]
			p["hand"] = [Vector3(-0.34, 0.12, 0.12), Vector3(0.34, 0.12, 0.12)]
		"point":
			p["elbow"] = [Vector3(-0.31, 1.22, 0.03), Vector3(0.36, 1.45, -0.22)]
			p["hand"] = [Vector3(-0.33, 0.95, -0.04), Vector3(0.42, 1.6, -0.62)]
		"brace":
			p["foot"] = [Vector3(-0.26, 0.0, -0.1), Vector3(0.26, 0.0, 0.1)]
			p["knee"] = [Vector3(-0.2, 0.48, -0.12), Vector3(0.2, 0.48, 0.0)]
			p["elbow"] = [Vector3(-0.38, 1.3, -0.1), Vector3(0.38, 1.38, -0.12)]
			p["hand"] = [Vector3(-0.42, 1.65, -0.2), Vector3(0.4, 1.75, -0.25)]
			p["prop"] = "hook"
		"radio":
			p["hip"] = Vector3(0, 0.08, 0)
			p["lean"] = 0.12
			p["knee"] = [Vector3(-0.14, 0.1, -0.44), Vector3(0.14, 0.1, -0.44)]
			p["foot"] = [Vector3(-0.16, -0.42, -0.52), Vector3(0.18, -0.38, -0.5)]
			p["elbow"] = [Vector3(-0.3, 0.42, -0.28), Vector3(0.3, 0.42, -0.28)]
			p["hand"] = [Vector3(-0.1, 0.78, -0.5), Vector3(0.14, 0.72, -0.52)]
		"drive":
			p["hip"] = Vector3(0, 0.5, 0)
			p["knee"] = [Vector3(-0.14, 0.62, -0.42), Vector3(0.14, 0.62, -0.42)]
			p["foot"] = [Vector3(-0.15, 0.1, -0.62), Vector3(0.15, 0.1, -0.62)]
			p["elbow"] = [Vector3(-0.3, 0.8, -0.22), Vector3(0.3, 0.8, -0.22)]
			p["hand"] = [Vector3(-0.2, 0.95, -0.45), Vector3(0.2, 0.95, -0.45)]
	return p


static func figure(st: SurfaceTool, xf: Transform3D, o: Dictionary, pose_name := "stand") -> void:
	var p := _pose(pose_name)
	var hip: Vector3 = p["hip"]
	var lean: float = p["lean"]
	var chest := hip + Vector3(0, 0.6, -lean)
	var up := (chest - hip).normalized()
	var coat: Color = o["coat"]
	var pants: Color = o["pants"]
	var skin: Color = o["skin"]
	var accent: Color = o["accent"]
	# Legs and boots.
	for s in 2:
		var hj := hip + Vector3(-0.12 if s == 0 else 0.12, 0, 0)
		var knee: Vector3 = p["knee"][s]
		var foot: Vector3 = p["foot"][s]
		MeshKit.beam(st, xf * hj, xf * knee, 0.17, pants)
		MeshKit.beam(st, xf * knee, xf * (foot + Vector3(0, 0.12, 0)), 0.15, pants)
		MeshKit.box(st, xf * Transform3D(Basis(), foot + Vector3(0, 0.07, -0.05)), Vector3(0.17, 0.15, 0.3), BOOT)
	# Torso, with a coat skirt.
	var torso := Transform3D(Basis(Quaternion(Vector3.UP, up)), hip)
	MeshKit.cylinder(st, xf * torso, 0.2, 0.26, 0.62, 7, coat)
	MeshKit.cylinder(st, xf * torso * Transform3D(Basis(), Vector3(0, -0.36, 0)), 0.29, 0.21, 0.4, 7, coat)
	MeshKit.box(st, xf * torso * Transform3D(Basis(), Vector3(0, 0.08, 0)), Vector3(0.46, 0.08, 0.36), accent)
	if o["pads"]:
		for s in [-1.0, 1.0]:
			var pad := torso * Transform3D(Basis(Vector3.BACK, -s * 0.5), Vector3(s * 0.27, 0.6, 0))
			MeshKit.cylinder(st, xf * pad, 0.12, 0.0, 0.26, 5, Color("8c8c8c"))
	if o["pack"]:
		MeshKit.box(st, xf * torso * Transform3D(Basis(), Vector3(0, 0.32, 0.25)), Vector3(0.38, 0.45, 0.2), Color("6d5a3c"))
	# Arms.
	for s in 2:
		var sh := chest + Vector3(-0.27 if s == 0 else 0.27, -0.06, 0)
		var elbow: Vector3 = p["elbow"][s]
		var hand: Vector3 = p["hand"][s]
		MeshKit.beam(st, xf * sh, xf * elbow, 0.13, coat)
		MeshKit.beam(st, xf * elbow, xf * hand, 0.12, coat)
		MeshKit.box(st, xf * Transform3D(Basis(), hand), Vector3(0.11, 0.11, 0.11), BOOT)
	# Head: goggles, mask, hood or hat.
	var neck := chest + Vector3(0, 0.04, 0)
	var head := xf * Transform3D(Basis(Quaternion(Vector3.UP, up)), neck)
	MeshKit.cylinder(st, head, 0.13, 0.12, 0.28, 8, skin)
	if o["goggles"]:
		MeshKit.box(st, head * Transform3D(Basis(), Vector3(0, 0.17, -0.1)), Vector3(0.28, 0.07, 0.07), BOOT)
		for s in [-1.0, 1.0]:
			MeshKit.cylinder(st, head * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s * 0.06, 0.17, -0.12)), 0.045, 0.045, 0.03, 8, LENS)
	if o["mask"]:
		var mask_col: Color = o["mask"] if o["mask"] is Color else Color("ece4d2")
		MeshKit.box(st, head * Transform3D(Basis(), Vector3(0, 0.07, -0.1)), Vector3(0.23, 0.12, 0.08), mask_col)
		MeshKit.cylinder(st, head * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.06, -0.13)), 0.05, 0.04, 0.06, 6, BOOT)
	if o["hood"]:
		MeshKit.cylinder(st, head * Transform3D(Basis(), Vector3(0, -0.02, 0.06)), 0.18, 0.11, 0.36, 8, accent)
	if o.get("phones", false):
		var band := Color("2a2220")
		for s in [-1.0, 1.0]:
			MeshKit.cylinder(st, head * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 0.17, 0.15, 0.02)), 0.075, 0.075, 0.06, 8, band)
			MeshKit.beam(st, head * Vector3(s * 0.19, 0.18, 0.02), head * Vector3(s * 0.1, 0.38, 0.02), 0.03, band)
		MeshKit.beam(st, head * Vector3(-0.1, 0.38, 0.02), head * Vector3(0.1, 0.38, 0.02), 0.03, band)
	if o["hat"]:
		MeshKit.cylinder(st, head * Transform3D(Basis(), Vector3(0, 0.25, 0)), 0.3, 0.3, 0.03, 10, accent)
		MeshKit.cylinder(st, head * Transform3D(Basis(), Vector3(0, 0.27, 0)), 0.14, 0.12, 0.14, 8, accent)
	# Props.
	match p["prop"]:
		"binoculars":
			for s in [-1.0, 1.0]:
				MeshKit.cylinder(st, xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s * 0.05, 1.68, -0.28)), 0.04, 0.04, 0.16, 6, BOOT)
		"hook":
			var a: Vector3 = p["hand"][1]
			MeshKit.beam(st, xf * (a + Vector3(0, -1.0, 0.25)), xf * (a + Vector3(0.05, 1.1, -0.4)), 0.06, Color("5b4131"))
			MeshKit.beam(st, xf * (a + Vector3(0.05, 1.1, -0.4)), xf * (a + Vector3(0.05, 0.85, -0.7)), 0.07, Color("8c8c8c"))


## Biscuit: a three-legged dog in goggles and a red bandana.
static func dog(st: SurfaceTool, xf: Transform3D) -> void:
	var fur := Color("c9925a")
	var white := Color("efe4cf")
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 0.42, 0)), Vector3(0.3, 0.28, 0.62), fur)
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 0.38, -0.12)), Vector3(0.31, 0.2, 0.25), white)
	MeshKit.box(st, xf * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.66, -0.36)), Vector3(0.24, 0.22, 0.26), fur)
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 0.6, -0.54)), Vector3(0.13, 0.11, 0.16), white)
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 0.63, -0.62)), Vector3(0.06, 0.05, 0.04), BOOT)
	for s in [-1.0, 1.0]:
		MeshKit.box(st, xf * Transform3D(Basis(Vector3.BACK, s * 0.5), Vector3(s * 0.12, 0.82, -0.32)), Vector3(0.06, 0.16, 0.1), Color("8a5a35"))
		MeshKit.cylinder(st, xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s * 0.06, 0.72, -0.49)), 0.045, 0.045, 0.03, 8, LENS)
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 0.72, -0.47)), Vector3(0.26, 0.06, 0.04), BOOT)
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 0.52, -0.26)), Vector3(0.32, 0.08, 0.14), Color("c8392b"))
	# Three legs: the front left is missing.
	for leg in [Vector3(0.1, 0, -0.22), Vector3(-0.1, 0, 0.22), Vector3(0.1, 0, 0.22)]:
		MeshKit.beam(st, xf * (leg + Vector3(0, 0.32, 0)), xf * leg, 0.08, fur)
	MeshKit.beam(st, xf * Vector3(0, 0.5, 0.3), xf * Vector3(0, 0.78, 0.45), 0.06, fur)


## A Frostwood "Stilt": a very tall, thin thing that stands still in the
## treeline and watches the road. Eyes go into `glow_st` so they shine.
static func stilt(st: SurfaceTool, glow_st: SurfaceTool, xf: Transform3D, col: Color, eye: Color) -> void:
	var hips := Vector3(0, 7.0, 0)
	for s in [-1.0, 1.0]:
		var knee := Vector3(s * 0.75, 3.9, 0.55)
		var foot := Vector3(s * 0.65, 0.0, -0.1)
		MeshKit.beam(st, xf * (hips + Vector3(s * 0.35, 0, 0)), xf * knee, 0.2, col)
		MeshKit.beam(st, xf * knee, xf * foot, 0.16, col)
		MeshKit.beam(st, xf * foot, xf * (foot + Vector3(s * 0.1, 0.0, -0.5)), 0.12, col)
	MeshKit.cylinder(st, xf * Transform3D(Basis(Vector3.RIGHT, 0.12), hips), 0.35, 0.5, 2.6, 6, col)
	var shoulder_y := 9.4
	for s in [-1.0, 1.0]:
		var sh := Vector3(s * 0.55, shoulder_y, -0.25)
		var elbow := Vector3(s * 1.0, 6.6, -0.1)
		var hand := Vector3(s * 0.85, 3.4, -0.35)
		MeshKit.beam(st, xf * sh, xf * elbow, 0.14, col)
		MeshKit.beam(st, xf * elbow, xf * hand, 0.12, col)
		for f in 3:
			MeshKit.beam(st, xf * hand, xf * (hand + Vector3(s * (0.05 + f * 0.08), -1.1 - f * 0.15, -0.1 + f * 0.08)), 0.05, col)
	var head := xf * Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 9.75, -0.45))
	MeshKit.box(st, head * Transform3D(Basis(), Vector3(0, 0.25, -0.15)), Vector3(0.42, 0.55, 0.75), col)
	# Antler-like branches.
	for s in [-1.0, 1.0]:
		var base := head * Vector3(s * 0.15, 0.5, 0.0)
		var tip := head * Vector3(s * 0.9, 1.9, 0.3)
		MeshKit.beam(st, base, tip, 0.07, col)
		MeshKit.beam(st, base.lerp(tip, 0.5), head * Vector3(s * 0.25, 1.6, 0.2), 0.05, col)
		MeshKit.beam(st, base.lerp(tip, 0.75), head * Vector3(s * 1.25, 1.55, 0.1), 0.05, col)
		MeshKit.box(glow_st, head * Transform3D(Basis(), Vector3(s * 0.12, 0.34, -0.53)), Vector3(0.18, 0.11, 0.06), eye)
