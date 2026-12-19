extends RefCounted
## Builds Old Marge, the crew's rolling home, from code: a battered cab-over
## expedition truck carrying a patched-together cabin. Modules bolt onto fixed
## mount points, so every upgrade grows the silhouette (docs/GAME_PLAN.md §3.2).
##
## build(modules) returns a Node3D "OldMarge" (local forward -Z, ground y = 0):
##   Body        MeshInstance3D: chassis, cab, cabin and fixed modules
##   Wheel_N     spin around local X; meta "radius"
##   Crew        MeshInstance3D: the crew riding on the roof
##   CrewInside  MeshInstance3D: Wren at the Echo radio, Biscuit on his bed
##               (hidden; shown for first-person shots)
##   Driver      the Hauler at the wheel (third-person shots)
##   DriverDot   Dot at the wheel while you walk around (hidden)
##   FPArms      your own arms on the wheel (hidden; first-person driving)
##   CabinLamp_N warm lights inside
##   Turret      (module "turret") yaw pivot with its gunner
##   Glow        lamps and lenses (unlit)
## Everything inside (CrewInside, Driver, DriverDot, FPArms, CabinLamp_N,
## Glow) is a child of Body, so it moves with the suspension.
##
## The cab and cabin are hollow: the player walks around inside while the
## rig drives (docs/GAME_PLAN.md §3.2). Eye height is about FLOOR_V + 1.65.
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
const FLOOR_V := 1.4
const WALL_T := 0.06
const WINDOWS_U := [1.3, -1.35, -3.3]
const WIN_HALF := 0.6
const WIN_V0 := 2.45
const WIN_V1 := 3.5
const PASS_HALF := 0.32
const REAR_WIN := [-0.44, 0.3, 2.35, 3.4]
## Roof hatch up to the deck: u0, u1, x0, x1.
const HATCH := [-1.0, -0.4, -1.05, -0.45]
## Driver's eye, wheel centre (rig frame).
const DRIVER_EYE := Vector3(-0.55, 2.86, -3.22)
const WHEEL_C := Vector3(-0.55, 2.42, -3.78)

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
const WALL_IN := Color("ecdcb6")
const FLOOR_COL := Color("6e4f36")
const SEAT := Color("6b3f2a")
const DASH := Color("3a3330")
const PAPER := Color("efe2c2")
const CURTAIN := Color("c8392b")
const BULB := Color("ffd98a")

const HAULER := {"coat": Color("6d5a3c"), "pants": Color("2f3440"), "skin": Color("e0b48c"), "accent": Color("c8392b"), "mask": Color("c8392b"), "hat": true}
const DOT := {"coat": Color("d9622b"), "pants": Color("39404f"), "skin": Color("6b4532"), "accent": Color("2f8f8a"), "pack": true}
const WREN := {"coat": Color("e0b13a"), "pants": Color("3d4a5c"), "skin": Color("d8a07a"), "accent": Color("e0b13a"), "hood": true, "mask": Color("2f8f8a"), "phones": true}


static func build(modules: Array = MODULES_HERO) -> Node3D:
	var rig := Node3D.new()
	rig.name = "OldMarge"
	var st := MeshKit.begin()
	var glow := MeshKit.begin()
	_chassis(st)
	_cab(st, glow, modules)
	_cab_interior(st, glow)
	_cabin(st, modules)
	_interior(st, glow)
	if "ram" in modules:
		_ram(st)
	if "deck" in modules:
		_deck(st, "rear_gun" in modules)
	if "lookout" in modules:
		_lookout(st, glow)
	_antenna(st, glow)
	var body := _node("Body", MeshKit.finish(st))
	rig.add_child(body)
	body.add_child(_node("Glow", MeshKit.finish(glow, MeshKit.glow())))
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
	body.add_child(_crew_inside())
	body.add_child(_driver("Driver", HAULER, true))
	body.add_child(_driver("DriverDot", DOT, false))
	body.add_child(_fp_arms())
	for i in 2:
		var lamp := OmniLight3D.new()
		lamp.name = "CabinLamp_%d" % i
		lamp.position = _p([0.0, -3.2][i], ROOF_V - 0.55, [0.55, 0.0][i])
		lamp.light_color = Color("ffcf8a")
		lamp.light_energy = 1.4
		lamp.omni_range = 4.5
		lamp.shadow_enabled = false
		body.add_child(lamp)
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


## Frames for _wall(): local X across, Y up, Z through the panel.
## Side wall at x (across = u), cross wall at u (across = x), flat at v (X = x, Y = u).
static func _side(x: float) -> Transform3D:
	return Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT), Vector3(x, 0, 0))


static func _face(u: float) -> Transform3D:
	return Transform3D(Basis(), _p(u, 0.0))


static func _flat(v: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0, -1), Vector3.UP), Vector3(0, v, 0))


## A flat panel spanning a0..a1 by b0..b1 in frame `xf`, with rectangular
## holes [a0, a1, b0, b1] cut out (windows, doorways, the roof hatch).
static func _wall(st: SurfaceTool, xf: Transform3D, a0: float, a1: float, b0: float, b1: float, holes: Array, t: float, col: Color) -> void:
	var xs: Array[float] = [a0, a1]
	var ys: Array[float] = [b0, b1]
	for h in holes:
		xs.append(clampf(float(h[0]), a0, a1))
		xs.append(clampf(float(h[1]), a0, a1))
		ys.append(clampf(float(h[2]), b0, b1))
		ys.append(clampf(float(h[3]), b0, b1))
	xs.sort()
	ys.sort()
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var w := xs[i + 1] - xs[i]
			var h := ys[j + 1] - ys[j]
			if w < 0.001 or h < 0.001:
				continue
			var c := Vector2(xs[i] + w * 0.5, ys[j] + h * 0.5)
			var open := false
			for hole in holes:
				if c.x > float(hole[0]) and c.x < float(hole[1]) and c.y > float(hole[2]) and c.y < float(hole[3]):
					open = true
			if not open:
				MeshKit.box(st, xf * Transform3D(Basis(), Vector3(c.x, c.y, 0.0)), Vector3(w, h, t), col)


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
	var hw := CAB_W * 0.5
	var t := WALL_T
	# Hollow shell: side walls follow the cab's profile around the door window.
	for s in [-1.0, 1.0]:
		var xf := Transform3D(Basis(), Vector3(s * (hw - t * 0.5), 0, 0))
		MeshKit.extrude(st, xf, PackedVector2Array([Vector2(2.55, 1.05), Vector2(4.4, 1.05), Vector2(4.6, 1.3), Vector2(4.6, 2.25), Vector2(2.55, 2.25)]), t, ORANGE)
		MeshKit.extrude(st, xf, PackedVector2Array([Vector2(2.55, 2.25), Vector2(4.6, 2.25), Vector2(4.574, 2.4), Vector2(2.55, 2.4)]), t, CREAM)
		MeshKit.extrude(st, xf, PackedVector2Array([Vector2(2.55, 2.4), Vector2(3.0, 2.4), Vector2(3.0, 3.2), Vector2(2.55, 3.2)]), t, CREAM)
		MeshKit.extrude(st, xf, PackedVector2Array([Vector2(4.15, 2.4), Vector2(4.574, 2.4), Vector2(4.437, 3.2), Vector2(4.15, 3.2)]), t, CREAM)
		MeshKit.extrude(st, xf, PackedVector2Array([Vector2(2.55, 3.2), Vector2(4.437, 3.2), Vector2(4.42, 3.3), Vector2(4.12, 3.5), Vector2(2.55, 3.5)]), t, CREAM)
		_span(st, 2.53, 4.6, 2.21, 2.3, s * hw, s * (hw + 0.02), CHROME)
	# Nose, floor, roof and back wall (with the walk-through into the cabin).
	_span(st, 4.56, 4.6, 1.3, 2.25, -hw, hw, ORANGE)
	_span(st, 4.4, 4.6, 1.05, 1.3, -hw, hw, ORANGE)
	_span(st, 2.55, 4.56, 1.3, FLOOR_V, -hw + t, hw - t, FLOOR_COL)
	MeshKit.extrude(st, Transform3D(), PackedVector2Array([Vector2(2.55, 3.44), Vector2(4.18, 3.44), Vector2(4.42, 3.3), Vector2(4.12, 3.5), Vector2(2.55, 3.5)]), CAB_W, CREAM)
	_wall(st, _face(2.55 + t * 0.5), -hw, hw, 1.3, 3.44, [[-PASS_HALF, PASS_HALF, FLOOR_V, 3.25]], t, CREAM)
	# Split windscreen: a frame on the slanted face, open panes.
	var ws := Transform3D(Basis(Vector3.RIGHT, Vector3(0, 1.05, 0.18).normalized(), Vector3(0, -0.18, 1.05).normalized()), _p(4.6, 2.25))
	_wall(st, ws, -hw, hw, 0.0, 1.065, [[-1.06, -0.06, 0.1, 0.98], [0.06, 1.06, 0.1, 0.98]], t, CREAM)
	# Mirrors on arms.
	for s in [-1.0, 1.0]:
		MeshKit.beam(st, _p(4.3, 2.6, s * 1.2), _p(4.45, 2.75, s * 1.6), 0.05, IRON)
		_span(st, 4.38, 4.52, 2.45, 2.95, s * 1.55, s * 1.72, IRON)
		_span(st, 4.37, 4.38, 2.5, 2.9, s * 1.57, s * 1.7, GLASS_HI)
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
	var t := WALL_T
	var top := ROOF_V - 0.04
	# Hollow shell with real window openings, so you can stand inside and look out.
	for s in [-1.0, 1.0]:
		var holes := []
		for u in WINDOWS_U:
			holes.append([u - WIN_HALF, u + WIN_HALF, WIN_V0, WIN_V1])
		if s < 0.0:
			holes.append([-0.15, 0.4, 2.8, 3.3])
		_wall(st, _side(s * (hw - t * 0.5)), -4.8, 2.45, 1.32, top, holes, t, CREAM)
	_wall(st, _face(2.45 - t * 0.5), -hw, hw, 1.32, top, [[-PASS_HALF, PASS_HALF, FLOOR_V, 3.25]], t, CREAM)
	_wall(st, _face(-4.8 + t * 0.5), -hw, hw, 1.32, top, [REAR_WIN], t, CREAM)
	_wall(st, _flat(ROOF_V - 0.02), -hw - 0.05, hw + 0.05, -4.85, 2.5, [[HATCH[2], HATCH[3], HATCH[0], HATCH[1]]], 0.08, IRON)
	_span(st, -4.8 + t, 2.45 - t, 1.3, FLOOR_V, -hw + t, hw - t, FLOOR_COL)
	# Outside: orange lower band with ribs, chrome strip.
	for s in [-1.0, 1.0]:
		_span(st, -4.82, 2.47, 1.35, 2.25, s * hw, s * (hw + 0.02), ORANGE)
		var u := -4.5
		while u < 2.3:
			_span(st, u - 0.03, u + 0.03, 1.4, 2.2, s * (hw + 0.02), s * (hw + 0.045), ORANGE_DARK)
			u += 0.55
		_span(st, -4.82, 2.47, 2.22, 2.3, s * hw, s * (hw + 0.04), CHROME)
	_span(st, -4.84, -4.8, 1.35, 2.25, -hw - 0.02, hw + 0.02, ORANGE)
	# Mismatched patch panels.
	_span(st, -2.66, -1.99, 2.35, 3.75, -hw - 0.03, -hw - 0.01, TEAL)
	_span(st, -0.72, 0.66, 2.4, 3.8, hw + 0.01, hw + 0.03, MUSTARD)
	_span(st, -4.6, -3.4, 1.45, 2.15, hw + 0.04, hw + 0.06, RUST)
	_span(st, -1.2, -0.4, 1.5, 2.0, -hw - 0.05, -hw - 0.03, RUST)
	# Window frames and sills; one boarded over with armour.
	for s in [-1.0, 1.0]:
		for u in WINDOWS_U:
			var boarded: bool = "armour" in modules and u == -3.3 and s > 0
			if boarded:
				_span(st, u - WIN_HALF - 0.04, u + WIN_HALF + 0.04, WIN_V0 - 0.04, WIN_V1 + 0.04, s * (hw + 0.01), s * (hw + 0.03), PLATE)
				_span(st, u - 0.45, u + 0.45, 2.92, 3.0, s * (hw + 0.03), s * (hw + 0.05), TYRE)
				continue
			for e in [-1.0, 1.0]:
				_span(st, u + e * WIN_HALF - 0.04, u + e * WIN_HALF + 0.04, WIN_V0 - 0.06, WIN_V1 + 0.06, s * (hw - 0.01), s * (hw + 0.05), WOOD)
			_span(st, u - WIN_HALF - 0.06, u + WIN_HALF + 0.06, WIN_V0 - 0.08, WIN_V0, s * (hw - 0.1), s * (hw + 0.07), WOOD)
	# Side door (closed) framing its little window.
	_wall(st, _side(-hw - 0.03), -0.3, 0.55, 1.4, 3.55, [[-0.15, 0.4, 2.8, 3.3]], 0.02, TEAL)
	for k in 2:
		_span(st, -0.3, 0.55, 0.8 + k * 0.32, 0.86 + k * 0.32, -hw - 0.05 - (1 - k) * 0.3, -hw - 0.05, IRON)
	# Rolled awning.
	MeshKit.cylinder(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), _p(2.2, 3.9, -hw - 0.15)), 0.13, 0.13, 6.6, 8, MUSTARD)
	# Rear wall: door, ladder, spare tyres.
	_wall(st, _face(-4.83), -0.56, 0.42, 1.45, 3.55, [REAR_WIN], 0.02, TEAL)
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


static func _deck(st: SurfaceTool, rear_gun: bool) -> void:
	var hw := BOX_W * 0.5
	_wall(st, _flat(ROOF_V + 0.04), -hw + 0.05, hw - 0.05, -4.7, 2.35, [[HATCH[2], HATCH[3], HATCH[0], HATCH[1]]], 0.08, WOOD)
	MeshKit.box(st, _at(HATCH[1] + 0.02, ROOF_V + 0.38, (HATCH[2] + HATCH[3]) * 0.5, Basis(Vector3.RIGHT, -0.25)), Vector3(0.62, 0.62, 0.05), IRON)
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
	# On the Kettle Run the water tank is strapped over the cab, out of the gunner's sightline.
	if rear_gun:
		MeshKit.cylinder(st, Transform3D(Basis(Vector3.BACK,PI*.5), _p(1.49,ROOF_V+.55,.85)),.45,.45,1.7,12,TEAL)
		for x in [-.61,.61]:
			MeshKit.cylinder(st, Transform3D(Basis(Vector3.BACK,PI*.5), _p(1.49,ROOF_V+.55,x)),.46,.46,.08,12,IRON)
		MeshKit.cylinder(st,_at(-3.25,ROOF_V),.58,.5,.42,12,PLATE)
		return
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
	if "rear_gun" in modules:
		# Leave a sight channel down the barrel when the nearest buggy is alongside.
		for s in [-1.0,1.0]:
			var cheek := Transform3D(Basis(Vector3.UP,s*.28), Vector3(s*.49,.85,-.44))
			MeshKit.box(st,cheek,Vector3(.36,.48,.065),PLATE)
			MeshKit.box(st,cheek * Transform3D(Basis(),Vector3(0,.19,.04)),Vector3(.36,.06,.024),HAZARD)
	else:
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


## The driver's cab: dashboard, wheel, seats, and the clutter of a life on the road.
static func _cab_interior(st: SurfaceTool, glow: SurfaceTool) -> void:
	var hw := CAB_W * 0.5 - WALL_T
	# Dashboard with an instrument binnacle in front of the driver.
	_span(st, 4.1, 4.56, FLOOR_V, 2.2, -hw, hw, DASH)
	_span(st, 3.98, 4.56, 2.2, 2.27, -hw, hw, Color("4a403a"))
	var bin := _at(4.02, 2.37, -0.55, Basis(Vector3.RIGHT, -0.45))
	MeshKit.box(st, bin, Vector3(0.62, 0.22, 0.12), DASH)
	for k in 3:
		var g := bin * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.19 + k * 0.19, 0.0, 0.06))
		MeshKit.cylinder(glow, g, 0.075, 0.075, 0.01, 10, Color("ffc46b") if k != 1 else Color("9ff2d8"))
		MeshKit.beam(st, bin * Vector3(-0.19 + k * 0.19, 0.0, 0.075), bin * Vector3(-0.19 + k * 0.19 + 0.04, 0.05, 0.075), 0.012, IRON)
	# The Echo tuner set into the dash: a big green dial that hisses with June's voice.
	MeshKit.box(st, _at(4.05, 2.12, 0.05), Vector3(0.42, 0.2, 0.12), Color("5b4a3a"))
	MeshKit.cylinder(glow, _at(3.985, 2.12, -0.02, Basis(Vector3.RIGHT, PI * 0.5)), 0.065, 0.065, 0.01, 12, Color("7dffb0"))
	for k in 3:
		MeshKit.cylinder(st, _at(3.985, 2.08, 0.14 + k * 0.05, Basis(Vector3.RIGHT, PI * 0.5)), 0.018, 0.018, 0.03, 6, CHROME)
	# Steering column and wheel, tilted toward the driver like a bus.
	var col_base := _p(4.12, 2.05, -0.55)
	MeshKit.beam(st, col_base, WHEEL_C, 0.07, IRON)
	var wb := Transform3D(Basis(Vector3.RIGHT, -0.64), WHEEL_C)
	var ring := 14
	for k in ring:
		var a0 := TAU * k / ring
		var a1 := TAU * (k + 1) / ring
		MeshKit.beam(st, wb * Vector3(cos(a0) * 0.23, sin(a0) * 0.23, 0), wb * Vector3(cos(a1) * 0.23, sin(a1) * 0.23, 0), 0.035, Color("2a2220"))
	for a in [PI * 0.0, PI, PI * 1.5]:
		MeshKit.beam(st, wb * Vector3.ZERO, wb * Vector3(cos(a) * 0.22, sin(a) * 0.22, 0), 0.03, CHROME)
	MeshKit.cylinder(st, wb * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.02)), 0.06, 0.06, 0.04, 8, Color("2a2220"))
	MeshKit.cylinder(st, wb * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.015)), 0.025, 0.025, 0.01, 6, HAZARD)
	# Seats, engine hump, gear stick.
	for s in [-1.0, 1.0]:
		_span(st, 3.05, 3.6, 1.75, 1.95, s * 0.27, s * 0.83, SEAT)
		MeshKit.box(st, _at(3.0, 2.48, s * 0.55, Basis(Vector3.RIGHT, -0.12)), Vector3(0.56, 1.0, 0.12), SEAT)
		_span(st, 3.2, 3.5, 1.4, 1.75, s * 0.35, s * 0.75, IRON)
	MeshKit.box(st, _at(3.02, 2.6, 0.55, Basis(Vector3.RIGHT, -0.12)), Vector3(0.58, 0.5, 0.14), MUSTARD)
	_span(st, 3.25, 4.1, FLOOR_V, 1.72, -0.22, 0.22, PLATE)
	MeshKit.beam(st, _p(3.6, 1.72, 0.0), _p(3.52, 2.1, -0.05), 0.03, IRON)
	MeshKit.cylinder(st, _at(3.52, 2.08, -0.05), 0.045, 0.04, 0.07, 6, CURTAIN)
	# Pedals.
	for x in [-0.72, -0.55, -0.38]:
		MeshKit.box(st, _at(3.95, 1.55, x, Basis(Vector3.RIGHT, 0.5)), Vector3(0.09, 0.16, 0.03), CHROME)
	# Dashboard life: a Biscuit bobblehead, a map, a thermos, an air freshener.
	MeshKit.box(st, _at(4.3, 2.33, 0.62), Vector3(0.09, 0.09, 0.14), Color("c9925a"))
	MeshKit.beam(st, _p(4.3, 2.37, 0.62), _p(4.3, 2.46, 0.62), 0.012, CHROME)
	MeshKit.box(st, _at(4.27, 2.5, 0.62, Basis(Vector3.UP, 0.3)), Vector3(0.1, 0.09, 0.1), Color("c9925a"))
	MeshKit.box(st, _at(4.22, 2.53, 0.62, Basis(Vector3.UP, 0.3)), Vector3(0.1, 0.025, 0.02), Color("2a2220"))
	MeshKit.box(st, _at(4.3, 2.285, 0.15, Basis(Vector3.UP, 0.25)), Vector3(0.5, 0.01, 0.35), PAPER)
	MeshKit.beam(st, _p(4.32, 2.29, 0.0), _p(4.25, 2.29, 0.35), 0.012, CURTAIN)
	MeshKit.cylinder(st, _at(3.98, 2.27, 0.82), 0.045, 0.045, 0.22, 8, TEAL)
	MeshKit.beam(st, _p(4.25, 3.43, 0.0), _p(4.25, 3.15, 0.0), 0.01, IRON)
	MeshKit.tri(st, _p(4.25, 3.15, 0.0), _p(4.25, 2.98, -0.06), _p(4.25, 2.98, 0.06), Color("3f8a3a"), Vector3.BACK)
	MeshKit.tri(st, _p(4.25, 3.15, 0.0), _p(4.25, 2.98, -0.06), _p(4.25, 2.98, 0.06), Color("3f8a3a"), Vector3.FORWARD)
	# Sun visor with June's photo tucked in it, and the CB handset on its cord.
	MeshKit.box(st, _at(4.12, 3.36, -0.55, Basis(Vector3.RIGHT, 0.35)), Vector3(0.62, 0.025, 0.24), Color("4a403a"))
	MeshKit.box(st, _at(4.07, 3.27, -0.42, Basis(Vector3.RIGHT, 0.35)), Vector3(0.12, 0.005, 0.15), PAPER)
	MeshKit.box(st, _at(4.068, 3.268, -0.42, Basis(Vector3.RIGHT, 0.35)), Vector3(0.05, 0.006, 0.08), Color("6d5a3c"))
	MeshKit.beam(st, _p(4.0, 3.43, 0.3), _p(3.92, 2.95, 0.32), 0.015, Color("2a2220"))
	MeshKit.box(st, _at(3.92, 2.9, 0.32), Vector3(0.07, 0.12, 0.05), Color("2a2220"))
	# Cab dome light.
	MeshKit.cylinder(glow, _at(3.4, 3.4, 0.0), 0.08, 0.06, 0.03, 8, BULB)


## The living cabin: where the crew cooks, sleeps, fixes things and listens for June.
static func _interior(st: SurfaceTool, glow: SurfaceTool) -> void:
	var hw := BOX_W * 0.5 - WALL_T
	var top := ROOF_V - 0.08
	# Ceiling panels with wooden ribs, wood wainscot below the windows.
	_wall(st, _flat(top - 0.02), -hw, hw, -4.75, 2.4, [[HATCH[2], HATCH[3], HATCH[0], HATCH[1]]], 0.04, WALL_IN)
	for u in [-4.2, -3.0, -1.7, 0.1, 1.3]:
		_span(st, u - 0.04, u + 0.04, top - 0.1, top - 0.04, -hw, hw, WOOD)
	for s in [-1.0, 1.0]:
		_span(st, -4.74, 2.39, FLOOR_V, 2.35, s * (hw - 0.02), s * hw, WOOD.darkened(0.1))
	_span(st, 2.37, 2.39, FLOOR_V, 2.35, -hw, -PASS_HALF, WOOD.darkened(0.1))
	_span(st, 2.37, 2.39, FLOOR_V, 2.35, PASS_HALF, hw, WOOD.darkened(0.1))
	# Floor rug down the middle.
	_span(st, -3.6, 1.6, FLOOR_V, FLOOR_V + 0.015, -0.4, 0.4, Color("8f3324"))
	_span(st, -3.5, 1.5, FLOOR_V + 0.015, FLOOR_V + 0.02, -0.3, 0.3, Color("c98a3a"))
	# Curtains beside some windows.
	for w in [[1.3, 1.0], [-1.35, -1.0], [1.3, -1.0]]:
		var u: float = w[0]
		var s: float = w[1]
		_span(st, u + WIN_HALF - 0.02, u + WIN_HALF + 0.2, WIN_V0 - 0.15, WIN_V1 + 0.05, s * (hw - 0.06), s * (hw - 0.03), CURTAIN)
		MeshKit.beam(st, _p(u - WIN_HALF - 0.1, WIN_V1 + 0.08, s * (hw - 0.05)), _p(u + WIN_HALF + 0.25, WIN_V1 + 0.08, s * (hw - 0.05)), 0.025, CHROME)

	# Front-left: the Echo radio, a tall old set, tubes glowing.
	_span(st, 1.95, 2.37, FLOOR_V, 2.3, -hw, -0.42, WOOD.darkened(0.25))
	_span(st, 2.0, 2.36, 2.3, 3.05, -1.2, -0.48, Color("5b4a3a"))
	MeshKit.cylinder(glow, _at(1.99, 2.72, -0.84, Basis(Vector3.RIGHT, -PI * 0.5)), 0.13, 0.13, 0.012, 14, Color("7dffb0"))
	MeshKit.beam(st, _p(1.98, 2.72, -0.84), _p(1.98, 2.82, -0.78), 0.015, CURTAIN)
	for k in 4:
		MeshKit.cylinder(st, _at(1.98, 2.43, -1.08 + k * 0.17, Basis(Vector3.RIGHT, -PI * 0.5)), 0.035, 0.035, 0.04, 6, CHROME)
	for k in 5:
		_span(st, 1.985, 1.995, 2.9 + k * 0.025, 2.91 + k * 0.025, -1.15, -0.55, IRON)
	MeshKit.cylinder(glow, _at(2.3, 3.07, -0.6), 0.03, 0.025, 0.12, 6, Color("ffb070"))
	MeshKit.cylinder(glow, _at(2.3, 3.07, -0.72), 0.03, 0.025, 0.12, 6, Color("ffb070"))
	_span(st, 1.6, 2.37, 3.3, 3.34, -hw, -0.45, WOOD)
	for k in 3:
		MeshKit.cylinder(st, _at(2.0 + k * 0.1, 3.34, -1.0 + k * 0.17), 0.05, 0.05, 0.14, 6, [Color("4f7d5e"), Color("b8322a"), Color("c9a35a")][k])
	# Wren's stool and the headphone cable.
	MeshKit.cylinder(st, _at(1.45, FLOOR_V, -0.8), 0.05, 0.05, 0.48, 5, IRON)
	MeshKit.cylinder(st, _at(1.45, FLOOR_V + 0.46, -0.8), 0.2, 0.2, 0.05, 8, SEAT)

	# Front-right: workbench with a vice, a half-rebuilt part and a pegboard of tools.
	_span(st, 1.75, 2.37, FLOOR_V, 2.28, PASS_HALF + 0.1, hw, WOOD.darkened(0.25))
	_span(st, 1.7, 2.37, 2.28, 2.34, PASS_HALF + 0.08, hw, WOOD)
	_span(st, 2.36, 2.38, 2.4, 3.7, PASS_HALF + 0.1, hw, Color("b98a52"))
	for k in 6:
		var x := PASS_HALF + 0.22 + k * 0.12
		var v := 2.95 + (k % 2) * 0.35
		MeshKit.beam(st, _p(2.35, v + 0.25, x), _p(2.35, v - 0.2, x), 0.03, [IRON, CHROME, CURTAIN][k % 3])
	MeshKit.box(st, _at(1.95, 2.42, 0.62), Vector3(0.14, 0.16, 0.2), IRON)
	MeshKit.cylinder(st, _at(2.05, 2.34, 0.95), 0.14, 0.14, 0.22, 8, PLATE)
	MeshKit.cylinder(st, _at(2.05, 2.56, 0.95), 0.08, 0.08, 0.12, 8, CHROME)
	MeshKit.cylinder(glow, _at(1.85, 3.1, 1.05), 0.07, 0.04, 0.08, 6, BULB)

	# Right side: map table, and the Echo board: June's photos, notes and red string.
	_span(st, -0.7, 0.62, 2.14, 2.2, 0.25, hw, WOOD)
	MeshKit.cylinder(st, _at(-0.05, FLOOR_V, 0.75), 0.06, 0.06, 0.74, 6, IRON)
	_span(st, -0.62, 0.55, 2.2, 2.205, 0.32, hw - 0.05, PAPER)
	var patches := [[-0.6, -0.1, 0.33, 0.8, Color("e9c792")], [-0.1, 0.53, 0.33, 0.7, Color("dfe8f2")], [-0.1, 0.53, 0.7, hw - 0.06, Color("8fb36a")], [-0.6, -0.1, 0.8, hw - 0.06, Color("a9c4d8")]]
	for pz in patches:
		_span(st, pz[0], pz[1], 2.205, 2.21, pz[2], pz[3], pz[4])
	MeshKit.beam(st, _p(-0.55, 2.215, 0.5), _p(0.1, 2.215, 0.62), 0.015, CURTAIN)
	MeshKit.beam(st, _p(0.1, 2.215, 0.62), _p(0.45, 2.215, 0.95), 0.015, CURTAIN)
	_span(st, -0.68, 0.6, 2.55, 3.45, hw - 0.02, hw, Color("a8784a"))
	var pins := [Vector2(-0.5, 3.25), Vector2(-0.15, 2.8), Vector2(0.2, 3.3), Vector2(0.45, 2.75), Vector2(0.05, 3.05)]
	for i in pins.size():
		var pp: Vector2 = pins[i]
		_span(st, pp.x - 0.09, pp.x + 0.09, pp.y - 0.07, pp.y + 0.07, hw - 0.03, hw - 0.02, PAPER if i != 2 else Color("6d5a3c"))
		if i > 0:
			var q: Vector2 = pins[i - 1]
			MeshKit.beam(st, _p(q.x, q.y, hw - 0.035), _p(pp.x, pp.y, hw - 0.035), 0.008, CURTAIN)
	# Hanging lamp over the table.
	MeshKit.beam(st, _p(0.0, top - 0.02, 0.55), _p(0.0, top - 0.45, 0.55), 0.01, IRON)
	MeshKit.cylinder(st, _at(0.0, top - 0.55, 0.55), 0.16, 0.06, 0.12, 8, TEAL)
	MeshKit.cylinder(glow, _at(0.0, top - 0.6, 0.55), 0.07, 0.07, 0.06, 8, BULB)

	# Left middle: ladder up through the roof hatch to the deck and the turret.
	var hx := (float(HATCH[2]) + float(HATCH[3])) * 0.5
	var hu := float(HATCH[1]) + 0.02
	for e in [-0.2, 0.2]:
		MeshKit.beam(st, _p(hu, FLOOR_V, hx + e), _p(hu, ROOF_V + 0.05, hx + e), 0.04, IRON)
	for k in 7:
		var v := FLOOR_V + 0.3 + k * 0.37
		MeshKit.beam(st, _p(hu, v, hx - 0.2), _p(hu, v, hx + 0.2), 0.03, CHROME)

	# Left: galley under the window. Stove, kettle, a pot, jars on a shelf.
	_span(st, -2.7, -0.82, FLOOR_V, 2.28, -hw, -0.72, WOOD.darkened(0.25))
	_span(st, -2.72, -0.8, 2.28, 2.34, -hw, -0.7, PLATE)
	for k in 2:
		MeshKit.cylinder(st, _at(-1.0 - k * 0.42, 2.34, -0.95), 0.12, 0.12, 0.015, 10, IRON)
	MeshKit.cylinder(glow, _at(-1.0, 2.35, -0.95), 0.08, 0.08, 0.005, 10, Color("ff8a2a"))
	MeshKit.cylinder(st, _at(-1.0, 2.36, -0.95), 0.1, 0.08, 0.18, 8, CURTAIN)
	MeshKit.beam(st, _p(-1.0, 2.5, -0.95), _p(-0.9, 2.56, -0.95), 0.02, IRON)
	MeshKit.cylinder(st, _at(-1.42, 2.36, -0.95), 0.15, 0.15, 0.16, 10, PLATE)
	MeshKit.cylinder(st, _at(-2.2, 2.34, -1.0), 0.16, 0.13, 0.07, 10, CHROME)
	_span(st, -2.7, -0.8, 3.62, 3.66, -hw, -0.95, WOOD)
	for k in 6:
		var u := -2.6 + k * 0.3
		MeshKit.cylinder(st, _at(u, 3.66, -1.1), 0.06, 0.06, 0.16, 6, [Color("c98a3a"), Color("8fb36a"), Color("b8322a")][k % 3])
	for k in 3:
		var u := -2.5 + k * 0.25
		MeshKit.beam(st, _p(u, top - 0.1, -0.85), _p(u, 3.2, -0.85), 0.01, IRON)
		MeshKit.cylinder(st, _at(u, 3.05, -0.85), 0.07, 0.09, 0.15, 8, [CHROME, PLATE, IRON][k])

	# Rear-right: bunks, curtains half drawn.
	for v in [FLOOR_V + 0.42, FLOOR_V + 1.45]:
		_span(st, -4.75, -2.75, v - 0.1, v, 0.42, hw, WOOD)
		_span(st, -4.7, -2.8, v, v + 0.14, 0.45, hw - 0.02, Color("8a9bb0"))
		_span(st, -4.1, -2.85, v + 0.14, v + 0.2, 0.47, hw - 0.03, [MUSTARD, Color("4f7d5e")][int(v > 2.0)])
		_span(st, -4.65, -4.35, v + 0.14, v + 0.26, 0.55, hw - 0.1, PAPER)
	for u in [-4.73, -2.77]:
		MeshKit.beam(st, _p(u, FLOOR_V, 0.44), _p(u, top - 0.1, 0.44), 0.06, WOOD)
	_span(st, -4.75, -4.45, FLOOR_V + 0.5, top - 0.15, 0.4, 0.43, CURTAIN)
	MeshKit.beam(st, _p(-4.75, top - 0.12, 0.42), _p(-2.75, top - 0.12, 0.42), 0.025, CHROME)
	# Rear-left: Biscuit's bed, crates and jerry cans by the back door.
	MeshKit.cylinder(st, _at(-3.65, FLOOR_V, -0.72), 0.42, 0.45, 0.12, 10, CURTAIN)
	MeshKit.cylinder(st, _at(-3.65, FLOOR_V + 0.1, -0.72), 0.3, 0.3, 0.04, 10, Color("efe4cf"))
	_span(st, -4.72, -4.2, FLOOR_V, FLOOR_V + 0.5, -hw, -0.55, Color("a07440"))
	_span(st, -4.65, -4.3, FLOOR_V + 0.5, FLOOR_V + 0.85, -hw, -0.75, Color("b98a52"))
	for k in 2:
		_span(st, -4.1 + k * 0.28, -3.88 + k * 0.28, FLOOR_V, FLOOR_V + 0.5, -hw, -1.0, JERRY)
	# Lamp over the bunks.
	MeshKit.beam(st, _p(-3.2, top - 0.02, 0.0), _p(-3.2, top - 0.4, 0.0), 0.01, IRON)
	MeshKit.cylinder(glow, _at(-3.2, top - 0.5, 0.0), 0.08, 0.08, 0.1, 8, BULB)


## Wren at the Echo radio with her headphones on, Biscuit on his bed.
static func _crew_inside() -> MeshInstance3D:
	var st := MeshKit.begin()
	FigureKit.figure(st, _at(1.45, FLOOR_V + 0.51, -0.8), FigureKit.outfit(WREN["coat"], WREN["pants"], WREN["skin"], WREN["accent"], WREN), "radio")
	FigureKit.dog(st, _at(-3.65, FLOOR_V + 0.12, -0.72, Basis(Vector3.UP, PI * 0.8)))
	var n := _node("CrewInside", MeshKit.finish(st))
	n.visible = false
	return n


static func _driver(node_name: String, o: Dictionary, shown: bool) -> MeshInstance3D:
	var st := MeshKit.begin()
	FigureKit.figure(st, _at(3.3, FLOOR_V + 0.05, -0.55), FigureKit.outfit(o["coat"], o["pants"], o["skin"], o["accent"], o), "drive")
	var n := _node(node_name, MeshKit.finish(st))
	n.visible = shown
	return n


## Your own arms reaching for the wheel, for the first-person driving view.
static func _fp_arms() -> MeshInstance3D:
	var st := MeshKit.begin()
	var wb := Basis(Vector3.RIGHT, -0.64)
	for s in [-1.0, 1.0]:
		var sh := DRIVER_EYE + Vector3(s * 0.2, -0.32, 0.05)
		var hand := WHEEL_C + wb * Vector3(s * 0.21, 0.04, 0.0)
		var elbow := sh.lerp(hand, 0.5) + Vector3(s * 0.12, -0.16, 0.0)
		MeshKit.limb(st, sh, elbow, 0.075, 0.065, 7, HAULER["coat"])
		MeshKit.limb(st, elbow, hand - (hand - elbow).normalized() * 0.08, 0.065, 0.055, 7, HAULER["coat"])
		MeshKit.limb(st, hand - (hand - elbow).normalized() * 0.12, hand - (hand - elbow).normalized() * 0.07, 0.062, 0.062, 7, HAULER["accent"])
		MeshKit.box(st, Transform3D(Basis.looking_at(hand - elbow, Vector3.UP), hand), Vector3(0.09, 0.07, 0.12), Color("5a3b26"))
	var n := _node("FPArms", MeshKit.finish(st))
	n.visible = false
	return n
