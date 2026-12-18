extends RefCounted
## Builds Old Marge, the crew's rolling home, from code: a battered cab-over
## expedition truck carrying a patched-together cabin. Modules bolt onto fixed
## mount points, so every upgrade grows the silhouette (docs/GAME_PLAN.md §3.2).
##
## build(modules) returns a Node3D "OldMarge" (local forward -Z, ground y = 0):
##   Body        MeshInstance3D: chassis, cab, cabin and fixed modules
##   Wheel_N     spin around local X; meta "radius"
##   Crew        MeshInstance3D: the crew riding on the roof
##   Turret      (module "turret") yaw pivot with its gunner
##   Glow        lamps and lenses (unlit)
## and, with module "trailer", meta "trailer" holds a separate Node3D the
## scene adds and places itself (meta "hitch_local" on both ends).

const MeshKit := preload("res://game/world/mesh_kit.gd")
const FigureKit := preload("res://game/characters/figure_kit.gd")

## The starting rig (T1: bare roof, crew riding on top) and the fitted-out
## rig used in marketing shots (T2: deck, ram, armour, turret, lookout, trailer).
const MODULES_START := ["crew"]
const MODULES_HERO := ["deck", "ram", "armour", "turret", "lookout", "trailer", "crew"]

const WHEEL_R := 0.62
const WHEEL_W := 0.46
const TRACK := 1.04
const AXLES := [3.0, -1.75, -3.1]
const HITCH_U := -5.05
const CAB_W := 2.4
const BOX_W := 2.6
const ROOF_V := 4.1

const ORANGE := Color("d9622b")
const ORANGE_DARK := Color("b44f22")
const CREAM := Color("f1e4c4")
const TEAL := Color("2f8f8a")
const MUSTARD := Color("e0b13a")
const RUST := Color("8a3b1c")
const GLASS := Color("22313f")
const GLASS_HI := Color("5d7d96")
const CHROME := Color("c9c2b5")
const IRON := Color("3b3433")
const PLATE := Color("5b5f66")
const TYRE := Color("24211f")
const WOOD := Color("8a6440")
const JERRY := Color("b8322a")
const LAMP := Color("fff1b8")
const HAZARD := Color("f2c230")


static func build(modules: Array = MODULES_HERO) -> Node3D:
	var rig := Node3D.new()
	rig.name = "OldMarge"
	var st := MeshKit.begin()
	var glow := MeshKit.begin()
	_chassis(st)
	_cab(st, glow, modules)
	_cabin(st, modules)
	if "ram" in modules:
		_ram(st)
	if "deck" in modules:
		_deck(st)
	if "lookout" in modules:
		_lookout(st, glow)
	_antenna(st, glow)
	rig.add_child(_node("Body", MeshKit.finish(st)))
	rig.add_child(_node("Glow", MeshKit.finish(glow, MeshKit.glow())))
	var wheel := _wheel_mesh(WHEEL_R, WHEEL_W)
	var n := 0
	for u in AXLES:
		for s in [-1.0, 1.0]:
			var w := _node("Wheel_%d" % n, wheel)
			w.position = Vector3(s * TRACK, WHEEL_R, -u)
			w.set_meta("radius", WHEEL_R)
			rig.add_child(w)
			n += 1
	if "turret" in modules:
		rig.add_child(_turret(modules))
	if "crew" in modules:
		rig.add_child(_crew(modules))
	if "trailer" in modules:
		rig.set_meta("trailer", _trailer())
	rig.set_meta("hitch_local", _p(HITCH_U, 1.0))
	return rig


static func _node(node_name: String, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	return mi


## Point from (forward, up, right) in metres.
static func _p(u: float, v: float, x: float = 0.0) -> Vector3:
	return Vector3(x, v, -u)


static func _at(u: float, v: float, x: float = 0.0, basis := Basis()) -> Transform3D:
	return Transform3D(basis, _p(u, v, x))


## Box from corner ranges in (u, v, x).
static func _span(st: SurfaceTool, u0: float, u1: float, v0: float, v1: float, x0: float, x1: float, col: Color) -> void:
	MeshKit.box(st, _at((u0 + u1) * 0.5, (v0 + v1) * 0.5, (x0 + x1) * 0.5), Vector3(absf(x1 - x0), absf(v1 - v0), absf(u1 - u0)), col)


static func _chassis(st: SurfaceTool) -> void:
	for s in [-1.0, 1.0]:
		_span(st, -4.9, 4.1, 0.75, 1.05, s * 0.45, s * 0.65, IRON)
	# Side lockers and a fuel tank between the axles.
	for s in [-1.0, 1.0]:
		_span(st, -0.95, 2.25, 0.72, 1.35, s * 1.0, s * 1.22, PLATE)
		for k in 3:
			var u := -0.5 + k * 1.0
			_span(st, u - 0.02, u + 0.02, 0.8, 1.28, s * 1.225, s * 1.235, IRON)
	# Mudguards over every wheel.
	for u in AXLES:
		for s in [-1.0, 1.0]:
			_span(st, u - 0.75, u + 0.75, 1.3, 1.38, s * (TRACK - 0.3), s * (TRACK + 0.3), TYRE)
	# Hitch.
	_span(st, -5.15, -4.85, 0.85, 1.1, -0.2, 0.2, IRON)


static func _cab(st: SurfaceTool, glow: SurfaceTool, modules: Array) -> void:
	var o := Transform3D()
	MeshKit.extrude(st, o, PackedVector2Array([
			Vector2(2.55, 1.05), Vector2(4.4, 1.05), Vector2(4.6, 1.3),
			Vector2(4.6, 2.25), Vector2(2.55, 2.25)]), CAB_W, ORANGE)
	MeshKit.extrude(st, o, PackedVector2Array([
			Vector2(2.55, 2.25), Vector2(4.6, 2.25), Vector2(4.42, 3.3),
			Vector2(4.12, 3.5), Vector2(2.55, 3.5)]), CAB_W, CREAM)
	MeshKit.box(st, _at(3.58, 2.25), Vector3(CAB_W + 0.04, 0.09, 2.1), CHROME)
	# Split windscreen on the slanted face.
	var slant := atan2(0.18, 1.05)
	for s in [-1.0, 1.0]:
		MeshKit.box(st, _at(4.53, 2.78, s * 0.56, Basis(Vector3.RIGHT, slant)), Vector3(1.0, 0.88, 0.04), GLASS)
	MeshKit.box(st, _at(4.54, 2.95, -0.75, Basis(Vector3.RIGHT, slant)), Vector3(0.22, 0.3, 0.045), GLASS_HI)
	# Door windows and mirrors.
	for s in [-1.0, 1.0]:
		_span(st, 3.0, 4.15, 2.4, 3.2, s * 1.2, s * 1.215, GLASS)
		MeshKit.beam(st, _p(4.3, 2.6, s * 1.2), _p(4.45, 2.75, s * 1.6), 0.05, IRON)
		_span(st, 4.38, 4.52, 2.45, 2.95, s * 1.55, s * 1.72, IRON)
	# Driver, just visible through the glass.
	FigureKit.figure(st, _at(3.75, 1.25, -0.55, Basis(Vector3.UP, 0.0)), FigureKit.outfit(Color("6b4a35"), Color("3b3a4a"), Color("c68a5e"), Color("c8392b"), {"hat": true}), "drive")
	# Nose: grille, round lamps, bumper.
	MeshKit.box(st, _at(4.62, 1.72), Vector3(1.4, 0.72, 0.05), IRON)
	for k in 4:
		MeshKit.box(st, _at(4.65, 1.47 + k * 0.17), Vector3(1.3, 0.04, 0.03), CHROME)
	for s in [-1.0, 1.0]:
		var lamp := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), _p(4.6, 1.75, s * 0.92))
		MeshKit.cylinder(st, lamp, 0.22, 0.22, 0.08, 10, CHROME)
		MeshKit.cylinder(glow, lamp * Transform3D(Basis(), Vector3(0, 0.05, 0)), 0.16, 0.16, 0.05, 10, LAMP)
	MeshKit.box(st, _at(4.68, 1.08), Vector3(CAB_W + 0.15, 0.26, 0.2), CHROME)
	# Roof light bar.
	_span(st, 4.0, 4.2, 3.5, 3.62, -1.0, 1.0, IRON)
	for k in 4:
		var x := -0.75 + k * 0.5
		MeshKit.cylinder(glow, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), _p(4.2, 3.6, x)), 0.1, 0.1, 0.06, 8, LAMP)
	# Exhaust stack behind the cab.
	MeshKit.cylinder(st, _at(2.45, 1.3, 1.2), 0.09, 0.09, 3.6, 6, IRON)
	MeshKit.cylinder(st, _at(2.45, 4.9, 1.2), 0.12, 0.1, 0.12, 6, TYRE)
	if "armour" in modules:
		for s in [-1.0, 1.0]:
			_span(st, 2.95, 4.25, 1.3, 2.15, s * 1.2, s * 1.24, PLATE)
			for r in [[3.05, 1.4], [4.15, 1.4], [3.05, 2.05], [4.15, 2.05]]:
				_span(st, r[0] - 0.04, r[0] + 0.04, r[1] - 0.04, r[1] + 0.04, s * 1.24, s * 1.26, CHROME)
		# Mesh guard over the windscreen.
		for k in 5:
			var x := -1.0 + k * 0.5
			MeshKit.beam(st, _p(4.66, 2.3, x), _p(4.48, 3.3, x), 0.05, IRON)


static func _cabin(st: SurfaceTool, modules: Array) -> void:
	var hw := BOX_W * 0.5
	# Shell: cream upper, orange lower band with ribs.
	_span(st, -4.8, 2.45, 1.35, ROOF_V, -hw, hw, CREAM)
	_span(st, -4.82, 2.47, 1.35, 2.25, -hw - 0.02, hw + 0.02, ORANGE)
	for s in [-1.0, 1.0]:
		var u := -4.5
		while u < 2.3:
			_span(st, u - 0.03, u + 0.03, 1.4, 2.2, s * (hw + 0.02), s * (hw + 0.045), ORANGE_DARK)
			u += 0.55
	_span(st, -4.82, 2.47, 2.22, 2.3, -hw - 0.04, hw + 0.04, CHROME)
	_span(st, -4.85, 2.5, ROOF_V - 0.06, ROOF_V + 0.02, -hw - 0.05, hw + 0.05, IRON)
	# Mismatched patch panels.
	_span(st, -3.7, -2.2, 2.4, 3.7, -hw - 0.03, -hw - 0.01, TEAL)
	_span(st, 0.3, 1.7, 2.5, 3.8, hw + 0.01, hw + 0.03, MUSTARD)
	_span(st, -4.6, -3.4, 1.45, 2.15, hw + 0.04, hw + 0.06, RUST)
	_span(st, -1.2, -0.4, 1.5, 2.0, -hw - 0.05, -hw - 0.03, RUST)
	# Windows with shutters; one boarded with armour.
	for s in [-1.0, 1.0]:
		for u in [1.3, -1.35, -3.3]:
			var boarded: bool = "armour" in modules and u == -3.3 and s > 0
			var col := PLATE if boarded else GLASS
			_span(st, u - 0.55, u + 0.55, 2.55, 3.4, s * (hw + 0.01), s * (hw + 0.03), col)
			if boarded:
				_span(st, u - 0.4, u + 0.4, 2.92, 3.0, s * (hw + 0.03), s * (hw + 0.05), TYRE)
			else:
				_span(st, u - 0.62, u - 0.56, 2.5, 3.45, s * (hw + 0.01), s * (hw + 0.05), WOOD)
				_span(st, u + 0.56, u + 0.62, 2.5, 3.45, s * (hw + 0.01), s * (hw + 0.05), WOOD)
	# Side door with fold-down steps.
	_span(st, -0.3, 0.55, 1.4, 3.55, -hw - 0.04, -hw - 0.02, TEAL)
	_span(st, -0.15, 0.4, 2.8, 3.3, -hw - 0.05, -hw - 0.04, GLASS)
	for k in 2:
		_span(st, -0.3, 0.55, 0.8 + k * 0.32, 0.86 + k * 0.32, -hw - 0.05 - (1 - k) * 0.3, -hw - 0.05, IRON)
	# Rolled awning.
	MeshKit.cylinder(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), _p(2.2, 3.9, -hw - 0.15)), 0.13, 0.13, 6.6, 8, MUSTARD)
	# Rear wall: door, ladder, spare tyres.
	_span(st, -4.84, -4.82, 1.45, 3.55, -0.5, 0.35, TEAL)
	_span(st, -4.86, -4.84, 2.8, 3.3, -0.35, 0.2, GLASS)
	for s in [0.75, 1.15]:
		MeshKit.beam(st, _p(-4.95, 1.2, s), _p(-4.95, ROOF_V + 0.9, s), 0.06, IRON)
	for k in 8:
		var v := 1.45 + k * 0.42
		MeshKit.beam(st, _p(-4.95, v, 0.75), _p(-4.95, v, 1.15), 0.05, IRON)
	var tyre_xf := Basis(Vector3.RIGHT, PI * 0.5)
	MeshKit.cylinder(st, Transform3D(tyre_xf, _p(-4.85, 2.0, -0.95)), 0.55, 0.55, 0.3, 12, TYRE)
	MeshKit.cylinder(st, Transform3D(tyre_xf, _p(-4.84, 2.0, -0.95)), 0.24, 0.24, 0.32, 8, CHROME)


static func _ram(st: SurfaceTool) -> void:
	MeshKit.extrude(st, Transform3D(), PackedVector2Array([
			Vector2(4.65, 0.5), Vector2(5.35, 0.62), Vector2(5.15, 1.5), Vector2(4.65, 1.55)]), 2.55, IRON)
	for k in 4:
		var x := -0.95 + k * 0.63
		MeshKit.box(st, _at(5.27, 1.05, x, Basis(Vector3.RIGHT, 0.22) * Basis(Vector3.BACK, 0.6)), Vector3(0.18, 0.9, 0.04), HAZARD)
	for x in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		MeshKit.cylinder(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), _p(5.25, 1.0, x)), 0.09, 0.0, 0.5, 5, CHROME)


static func _deck(st: SurfaceTool) -> void:
	var hw := BOX_W * 0.5
	_span(st, -4.7, 2.35, ROOF_V, ROOF_V + 0.08, -hw + 0.05, hw - 0.05, WOOD)
	for k in 12:
		var u := -4.5 + k * 0.58
		_span(st, u - 0.015, u + 0.015, ROOF_V + 0.08, ROOF_V + 0.09, -hw + 0.06, hw - 0.06, Color("6b4b2f"))
	# Railing.
	var corners := [_p(2.35, ROOF_V, -hw), _p(2.35, ROOF_V, hw), _p(-4.75, ROOF_V, hw), _p(-4.75, ROOF_V, -hw)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var n := int(ceil(a.distance_to(b) / 1.2))
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			MeshKit.beam(st, p, p + Vector3(0, 0.85, 0), 0.06, IRON)
		if i == 2:
			continue  # Ladder gap at the back.
		MeshKit.beam(st, a + Vector3(0, 0.85, 0), b + Vector3(0, 0.85, 0), 0.06, IRON)
		MeshKit.beam(st, a + Vector3(0, 0.45, 0), b + Vector3(0, 0.45, 0), 0.05, IRON)
	# Water tank, solar panel, crates, stovepipe, potted plants, laundry line.
	MeshKit.cylinder(st, Transform3D(Basis(Vector3.BACK, PI * 0.5), _p(-1.6, ROOF_V + 0.55, 0.85)), 0.45, 0.45, 1.7, 10, TEAL)
	var panel := _at(-0.05, ROOF_V + 0.45, 0.35, Basis(Vector3.RIGHT, -0.35))
	MeshKit.box(st, panel, Vector3(1.5, 0.06, 1.1), Color("223a63"))
	MeshKit.box(st, panel * Transform3D(Basis(), Vector3(0, 0.035, 0)), Vector3(0.04, 0.02, 1.1), CHROME)
	MeshKit.beam(st, _p(-0.05, ROOF_V, 0.35), _p(-0.05, ROOF_V + 0.4, 0.35), 0.06, IRON)
	MeshKit.box(st, _at(-2.9, ROOF_V + 0.33, -0.7, Basis(Vector3.UP, 0.2)), Vector3(0.7, 0.5, 0.7), Color("a07440"))
	MeshKit.box(st, _at(-2.85, ROOF_V + 0.78, -0.65, Basis(Vector3.UP, -0.15)), Vector3(0.5, 0.4, 0.5), Color("b98a52"))
	for k in 3:
		_span(st, -3.6, -3.35, ROOF_V + 0.08, ROOF_V + 0.6, 0.2 + k * 0.3, 0.42 + k * 0.3, JERRY if k != 1 else Color("2f6e3b"))
	MeshKit.cylinder(st, _at(-4.2, ROOF_V, -0.9), 0.12, 0.12, 1.5, 6, IRON)
	MeshKit.cylinder(st, _at(-4.2, ROOF_V + 1.5, -0.9), 0.22, 0.0, 0.2, 6, IRON)
	for k in 2:
		var u := 0.9 + k * 0.5
		MeshKit.cylinder(st, _at(u, ROOF_V + 0.08, -1.05), 0.16, 0.2, 0.3, 6, Color("b3562d"))
		MeshKit.cylinder(st, _at(u, ROOF_V + 0.38, -1.05), 0.26, 0.0, 0.55, 6, Color("3f8a3a"))
	var line_a := _p(-4.75, ROOF_V + 0.85, -hw)
	var line_b := _p(-1.2, ROOF_V + 0.85, -hw)
	MeshKit.beam(st, line_a, line_b, 0.02, IRON)
	var cloth := [Color("c8392b"), Color("f1e4c4"), Color("2f8f8a"), Color("e0b13a")]
	for k in 4:
		var p := line_a.lerp(line_b, 0.15 + k * 0.22)
		MeshKit.box(st, Transform3D(Basis(), p + Vector3(0, -0.22, 0)), Vector3(0.03, 0.42, 0.38), cloth[k])


static func _lookout(st: SurfaceTool, glow: SurfaceTool) -> void:
	var base := _p(-3.95, ROOF_V, 0.55)
	var top_v := ROOF_V + 3.0
	MeshKit.cylinder(st, Transform3D(Basis(), base), 0.12, 0.1, 3.0, 6, IRON)
	for s in [-1.0, 1.0]:
		MeshKit.beam(st, base + Vector3(s * 0.7, 0, 0), base + Vector3(0, 1.6, 0), 0.06, IRON)
		MeshKit.beam(st, base + Vector3(0, 0, s * 0.7), base + Vector3(0, 1.6, 0), 0.06, IRON)
	var plat := Transform3D(Basis(), base + Vector3(0, 3.0, 0))
	MeshKit.cylinder(st, plat, 0.85, 0.85, 0.1, 8, WOOD)
	for k in 8:
		var a := TAU * k / 8.0
		var p := plat * Vector3(cos(a) * 0.82, 0.1, sin(a) * 0.82)
		var q := plat * Vector3(cos(a + TAU / 8.0) * 0.82, 0.1, sin(a + TAU / 8.0) * 0.82)
		MeshKit.beam(st, p, p + Vector3(0, 0.8, 0), 0.05, IRON)
		MeshKit.beam(st, p + Vector3(0, 0.8, 0), q + Vector3(0, 0.8, 0), 0.05, IRON)
	# Searchlight and a ragged flag.
	var light := plat * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-0.5, 1.0, -0.3))
	MeshKit.cylinder(st, light, 0.22, 0.26, 0.4, 8, IRON)
	MeshKit.cylinder(glow, light * Transform3D(Basis(), Vector3(0, 0.38, 0)), 0.2, 0.2, 0.04, 8, LAMP)
	var mast_top := plat * Vector3(0, 2.4, 0)
	MeshKit.beam(st, plat * Vector3(0, 0.1, 0), mast_top, 0.05, IRON)
	MeshKit.tri(st, mast_top, mast_top + Vector3(0, -0.5, 0), mast_top + Vector3(0, -0.2, 0.9), ORANGE, Vector3.LEFT)
	MeshKit.tri(st, mast_top, mast_top + Vector3(0, -0.5, 0), mast_top + Vector3(0, -0.2, 0.9), ORANGE, Vector3.RIGHT)


static func _antenna(st: SurfaceTool, glow: SurfaceTool) -> void:
	# The Echo radio mast: June's old rig, the most important part of Marge.
	var a := _p(2.7, 3.5, -1.0)
	var b := _p(2.55, 7.2, -1.15)
	MeshKit.beam(st, a, b, 0.05, IRON)
	MeshKit.box(glow, Transform3D(Basis(), b), Vector3(0.18, 0.18, 0.18), Color("ff3b30"))
	for k in 3:
		var p := a.lerp(b, 0.45 + k * 0.17)
		MeshKit.beam(st, p - Vector3(0.0, 0, 0.35 - k * 0.08), p + Vector3(0.0, 0, 0.35 - k * 0.08), 0.03, IRON)


static func _turret(modules: Array) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "Turret"
	pivot.position = _p(1.55, ROOF_V + 0.08, 0.0)
	var st := MeshKit.begin()
	MeshKit.cylinder(st, Transform3D(), 0.5, 0.45, 0.3, 8, IRON)
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 0.55, 0)), Vector3(0.55, 0.5, 0.7), PLATE)
	# Harpoon launcher.
	var barrel := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.08), Vector3(0, 0.72, -0.2))
	MeshKit.cylinder(st, barrel, 0.12, 0.1, 1.9, 8, IRON)
	MeshKit.cylinder(st, barrel * Transform3D(Basis(), Vector3(0, 1.9, 0)), 0.1, 0.0, 0.35, 6, JERRY)
	for s in [-1.0, 1.0]:
		MeshKit.beam(st, Vector3(s * 0.08, 0.75, -1.55), Vector3(s * 0.32, 0.75, -1.85), 0.05, CHROME)
	MeshKit.box(st, Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.95, -0.45)), Vector3(1.2, 0.7, 0.06), PLATE)
	for k in 3:
		MeshKit.box(st, Transform3D(Basis(Vector3.RIGHT, 0.25) * Basis(Vector3.BACK, 0.6), Vector3(-0.35 + k * 0.35, 0.95, -0.49)), Vector3(0.12, 0.7, 0.02), HAZARD)
	MeshKit.beam(st, Vector3(-0.25, 0.75, 0.15), Vector3(-0.25, 0.95, 0.35), 0.05, IRON)
	MeshKit.beam(st, Vector3(0.25, 0.75, 0.15), Vector3(0.25, 0.95, 0.35), 0.05, IRON)
	if "crew" in modules:
		var gunner := FigureKit.outfit(Color("55634a"), Color("3d3a33"), Color("a8714f"), Color("8c8c8c"), {"mask": Color("3b3433"), "hood": true})
		FigureKit.figure(st, Transform3D(Basis(), Vector3(0, 0.0, 0.95)), gunner, "turret")
	pivot.add_child(_node("TurretMesh", MeshKit.finish(st)))
	return pivot


static func _crew(modules: Array) -> MeshInstance3D:
	var st := MeshKit.begin()
	var deck := ROOF_V + 0.08
	# Dot, the mechanic: sits on the roof edge, legs over the side.
	var dot := FigureKit.outfit(Color("d9622b"), Color("39404f"), Color("6b4532"), TEAL, {"pack": true})
	FigureKit.figure(st, Transform3D(Basis(Vector3.UP, -PI * 0.5), _p(-2.2, deck + 0.02, BOX_W * 0.5 + 0.05)), dot, "sit")
	# The Hauler (the player): standing at the back, pointing at what's chasing them.
	var hauler := FigureKit.outfit(Color("6d5a3c"), Color("2f3440"), Color("e0b48c"), Color("c8392b"), {"mask": Color("c8392b"), "hat": true})
	FigureKit.figure(st, Transform3D(Basis(Vector3.UP, PI), _p(-4.1, deck, -0.65)), hauler, "point")
	# Biscuit.
	FigureKit.dog(st, Transform3D(Basis(Vector3.UP, 0.4), _p(0.5, deck, -0.75)))
	if "lookout" in modules:
		# Wren, 16, keeps watch from the crow's nest.
		var wren := FigureKit.outfit(Color("e0b13a"), Color("3d4a5c"), Color("d8a07a"), Color("e0b13a"), {"hood": true, "mask": Color("2f8f8a")})
		FigureKit.figure(st, Transform3D(Basis(Vector3.UP, PI * 0.85), _p(-3.95, ROOF_V + 3.1, 0.55)), wren, "binoculars")
	return _node("Crew", MeshKit.finish(st))


## A two-wheel greenhouse trailer: the crew's food, and the "cart" of the plan.
static func _trailer() -> Node3D:
	var t := Node3D.new()
	t.name = "Trailer"
	var st := MeshKit.begin()
	var hw := 1.15
	_span(st, -2.0, 2.0, 0.85, 1.65, -hw, hw, ORANGE)
	_span(st, -2.02, 2.02, 1.62, 1.7, -hw - 0.02, hw + 0.02, CHROME)
	for k in 7:
		var u := -1.8 + k * 0.6
		_span(st, u - 0.03, u + 0.03, 0.9, 1.6, -hw - 0.025, hw + 0.025, ORANGE_DARK)
	# Glass greenhouse roof on a frame, with plants inside.
	var arch := PackedVector2Array()
	for k in 7:
		var a := PI * k / 6.0
		arch.append(Vector2(cos(a) * hw, 1.7 + sin(a) * 1.05))
	for k in 6:
		var a0 := arch[k]
		var a1 := arch[k + 1]
		var mid := (a0 + a1) * 0.5
		var out := Vector3(mid.x, mid.y - 1.7, 0).normalized()
		MeshKit.quad(st, Vector3(a0.x, a0.y, 1.95), Vector3(a1.x, a1.y, 1.95), Vector3(a1.x, a1.y, -1.95), Vector3(a0.x, a0.y, -1.95), Color("a9d8d2"), out)
	for u in [-1.95, -0.65, 0.65, 1.95]:
		for k in 6:
			MeshKit.beam(st, Vector3(arch[k].x, arch[k].y, -u), Vector3(arch[k + 1].x, arch[k + 1].y, -u), 0.06, IRON)
	for end in [-1.96, 1.96]:
		var pts := []
		for k in 7:
			pts.append(Vector3(arch[k].x, arch[k].y, end))
		for k in range(1, 6):
			MeshKit.tri(st, Vector3(0, 1.7, end), pts[k], pts[k + 1], Color("8fc4be"), Vector3(0, 0, signf(end)))
		MeshKit.tri(st, Vector3(0, 1.7, end), pts[0], pts[1], Color("8fc4be"), Vector3(0, 0, signf(end)))
	# Drawbar to the hitch.
	for s in [-1.0, 1.0]:
		MeshKit.beam(st, Vector3(s * 0.7, 1.0, -2.0), Vector3(0, 1.0, -3.6), 0.1, IRON)
	_span(st, -2.08, -2.02, 1.0, 1.45, 0.6, 1.0, JERRY)
	_span(st, -2.08, -2.02, 1.0, 1.45, -1.0, -0.6, JERRY)
	t.add_child(_node("TrailerBody", MeshKit.finish(st)))
	var wheel := _wheel_mesh(0.55, 0.4)
	for s in [-1.0, 1.0]:
		var w := _node("Wheel", wheel)
		w.position = Vector3(s * 1.0, 0.55, 0.0)
		w.set_meta("radius", 0.55)
		t.add_child(w)
	t.set_meta("hitch_local", Vector3(0, 1.0, -3.6))
	return t


static func _wheel_mesh(r: float, w: float) -> ArrayMesh:
	var st := MeshKit.begin()
	var axle := Basis(Vector3.BACK, PI * 0.5)
	MeshKit.cylinder(st, Transform3D(axle, Vector3(w * 0.5, 0, 0)), r, r, w, 12, TYRE)
	# Chunky tread blocks so the wheels read as off-road and show their spin.
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		var b := Basis(Vector3.RIGHT, a)
		MeshKit.box(st, Transform3D(b, b * Vector3(0, r, 0)), Vector3(w + 0.02, 0.08, 0.16), TYRE)
	MeshKit.cylinder(st, Transform3D(axle, Vector3(w * 0.5 + 0.015, 0, 0)), r * 0.5, r * 0.5, w + 0.03, 8, MUSTARD)
	MeshKit.cylinder(st, Transform3D(axle, Vector3(w * 0.5 + 0.03, 0, 0)), r * 0.16, r * 0.16, w + 0.06, 6, IRON)
	return MeshKit.finish(st)
