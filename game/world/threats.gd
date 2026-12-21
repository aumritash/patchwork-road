extends RefCounted
## Everything in the hook scene that says "this road wants you dead":
## Picker raider buggies, wrecks, a Picker totem, a giant's ribcage over the
## road, smoke on the horizon, scavenger birds, and in Frostwood the Stilts
## and the eyes between the trees. All generated in code.

const MeshKit := preload("res://game/world/mesh_kit.gd")
const FigureKit := preload("res://game/characters/figure_kit.gd")
const Seam := preload("res://game/world/seam.gd")
const Route := preload("res://game/world/route.gd")
const TerrainBuilder := preload("res://game/world/terrain_builder.gd")
const Solids := preload("res://game/world/solids.gd")

const RUST_RED := Color("8f3324")
const SCRAP := Color("6e6a66")
const IRON := Color("3b3433")
const CHAR := Color("3a2e2a")
const CHAR_RUST := Color("6b3a24")
const BONE := Color("ede3cc")
const BONE_SHADE := Color("cfc2a4")
const BONE_DIRT := Color("a8895f")
const HAZARD := Color("f2c230")
const CHROME := Color("c9c2b5")
const TYRE := Color("24211f")
const STILT := Color("1c2234")
const EYE := Color("c8fbff")
const DUST := Color("e2b98a")
const SMOKE := Color("2b2427")
const FIRE := Color("ff8a2a")


## Static set dressing for both Patches, plus the circling birds (node "Skimmers").
## `with_stilts` false leaves the Stilts out, for scenes that animate their own.
static func build_set(with_stilts := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Threats"
	var st := MeshKit.begin()
	var glow := MeshKit.begin()
	_wrecks(st)
	_totem(st, Route.point(-8.0) + Route.right(-8.0) * 17.0)
	if with_stilts:
		_ribcage(st, -42.0, -84.0)
	else:
		_ribcage(st, 248.0, 202.0)
	_frost_wreck(st, -262.0-Seam.extra)
	if with_stilts:
		_stilts(st, glow)
	_forest_eyes(glow)
	var m := MeshInstance3D.new()
	m.name = "ThreatSet"
	m.mesh = MeshKit.finish(st)
	root.add_child(m)
	var g := MeshInstance3D.new()
	g.name = "ThreatGlow"
	g.mesh = MeshKit.finish(glow, MeshKit.glow())
	root.add_child(g)
	root.add_child(_skimmers(Vector3(Route.x_at(-60.0) - 10.0, 42.0, -60.0)))
	# Black smoke on the horizon: something out here is burning, and Pickers did it.
	for p in [Vector3(-320.0, 0.0, 380.0), Vector3(260.0, 0.0, 520.0), Vector3(170.0, 0.0, -110.0), Vector3(-230.0, 0.0, -40.0)]:
		var smoke := make_puffs(SMOKE, 16.0, 18.0, 12.0, 220)
		smoke.spread = 10.0
		smoke.gravity.x = 1.4
		smoke.position = Vector3(p.x, TerrainBuilder.height(p.x, p.z), p.z)
		root.add_child(smoke)
	# Two wrecks still burning right beside the road.
	var burn := MeshKit.begin()
	for w in [[-30.0, -1.0, 13.0], [-140.0, -1.0, 17.0]]:
		var z: float = w[0]
		var side: float = w[1]
		var dist: float = w[2]
		var p := Route.point(z) + Route.right(z) * side * dist
		p.y = _ground(p.x, p.z) - 0.3
		Solids.add(p.x, p.z, 2.2)
		_car_hulk(burn, Transform3D(Basis(Vector3.UP, z * 0.37) * Basis(Vector3.BACK, 0.12), p), CHAR)
		var smoke := make_puffs(SMOKE, 5.0, 7.0, 4.0, 160)
		smoke.spread = 12.0
		smoke.gravity.x = 1.0
		smoke.position = p + Vector3(0, 1.2, 0)
		root.add_child(smoke)
		var fire := make_puffs(FIRE, 1.6, 4.0, 0.9, 36, true)
		fire.position = p + Vector3(0, 0.9, 0)
		root.add_child(fire)
	var bm := MeshInstance3D.new()
	bm.name = "BurningWrecks"
	bm.mesh = MeshKit.finish(burn)
	root.add_child(bm)
	return root


## A Picker dune buggy with a driver and a hook-man, plus its dust trail.
static func buggy(seed_value: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var root := Node3D.new()
	root.name = "Picker%d" % seed_value
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var st := MeshKit.begin()
	var paint: Color = [RUST_RED, Color("24787a"), Color("d99429")][seed_value % 3]
	MeshKit.extrude(st, Transform3D(), PackedVector2Array([
			Vector2(-1.7, 0.45), Vector2(1.9, 0.45), Vector2(2.15, 0.7), Vector2(1.2, 0.98),
			Vector2(-1.0, 1.02), Vector2(-1.7, 0.9)]), 1.35, paint)
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 1.15, 1.25)), Vector3(0.8, 0.5, 0.7), IRON)
	for s in [-1.0, 1.0]:
		MeshKit.beam(st, Vector3(s * 0.3, 1.3, 1.5), Vector3(s * 0.35, 2.1, 1.85), 0.1, SCRAP)
	# Roll cage.
	for s in [-1.0, 1.0]:
		MeshKit.beam(st, Vector3(s * 0.62, 1.0, 0.85), Vector3(s * 0.55, 2.15, 0.6), 0.08, IRON)
		MeshKit.beam(st, Vector3(s * 0.62, 0.95, -0.6), Vector3(s * 0.5, 2.0, -0.1), 0.08, IRON)
		MeshKit.beam(st, Vector3(s * 0.55, 2.15, 0.6), Vector3(s * 0.5, 2.0, -0.1), 0.08, IRON)
	MeshKit.beam(st, Vector3(-0.55, 2.15, 0.6), Vector3(0.55, 2.15, 0.6), 0.08, IRON)
	MeshKit.beam(st, Vector3(-0.5, 2.0, -0.1), Vector3(0.5, 2.0, -0.1), 0.08, IRON)
	# Spiked ram with hazard stripes.
	MeshKit.box(st, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 0.75, -2.15)), Vector3(1.8, 0.5, 0.12), SCRAP)
	for k in 3:
		MeshKit.box(st, Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.BACK, 0.6), Vector3(-0.55 + k * 0.55, 0.75, -2.22)), Vector3(0.14, 0.5, 0.03), HAZARD)
	for x in [-0.7, 0.0, 0.7]:
		MeshKit.cylinder(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, 0.8, -2.2)), 0.07, 0.0, 0.45, 5, CHROME)
	# Pickers collect hubcaps.
	for k in 3:
		for s in [-1.0, 1.0]:
			var hc := Transform3D(Basis(Vector3.BACK, s * PI * 0.5), Vector3(s * 0.7, 0.72, -0.8 + k * 0.7))
			MeshKit.cylinder(st, hc, 0.2, 0.2, 0.03, 8, CHROME)
	# Whip pole with a ragged flag.
	var pole_top := Vector3(-0.55, 4.4, 1.75)
	MeshKit.beam(st, Vector3(-0.55, 1.0, 1.5), pole_top, 0.05, IRON)
	for k in 3:
		var y := pole_top.y - 0.1 - k * 0.32
		var col := Color("c8392b") if k != 1 else Color("1b1416")
		MeshKit.tri(st, Vector3(-0.55, y, pole_top.z), Vector3(-0.55, y - 0.3, pole_top.z), Vector3(-0.5, y - 0.2, pole_top.z + 0.8 + k * 0.15), col, Vector3.LEFT)
		MeshKit.tri(st, Vector3(-0.55, y, pole_top.z), Vector3(-0.55, y - 0.3, pole_top.z), Vector3(-0.5, y - 0.2, pole_top.z + 0.8 + k * 0.15), col, Vector3.RIGHT)
	# The crew: a masked driver and a hook-man riding the back.
	var mask: Color = [Color("ece4d2"),Color("64cdc8"),Color("f29b32")][seed_value%3]
	var driver := FigureKit.outfit(paint.darkened(.23), Color("2d2a26"), Color("b07a55"), Color("c8392b"), {"mask": mask, "pads": true})
	FigureKit.figure(st, Transform3D(Basis(), Vector3(-0.25, 0.55, 0.15)), driver, "drive")
	var hook := FigureKit.outfit(paint, Color("2d2a26"), Color("8a5a3c"), Color("1b1416"), {"mask": mask, "pads": true, "goggles": true})
	FigureKit.figure(st, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)), Vector3(0.3, 1.02, 1.05)), hook, "brace")
	# Red stripes painted on the masks read from far away.
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.finish(st)
	body.add_child(mi)
	for w in [[-1, 1.35, .42], [1, 1.35, .42], [-1, -1.2, .58], [1, -1.2, .58]]:
		var wn := preload("res://assets/models/split_rim.glb").instantiate() as Node3D
		wn.name = "Wheel"
		wn.scale = Vector3.ONE * (float(w[2])/.62)
		wn.position = Vector3(w[0] * 1.0, w[2], -w[1])
		wn.set_meta("radius", w[2])
		root.add_child(wn)
	var dust := make_puffs(DUST, 0.7, 2.2, 1.1, 36)
	dust.name = "Dust"
	dust.position = Vector3(0, 0.3, 1.6)
	root.add_child(dust)
	return root


## Low-poly puffs that get inked like everything else: dust, snow spray, smoke,
## or (with `glowing`) fire that ignores the light.
static func make_puffs(col: Color, size: float, rise: float, life: float, amount: int, glowing := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.6
	p.direction = Vector3.UP
	p.spread = 35.0
	p.gravity = Vector3(0.0, rise * 0.25, 0.0)
	p.initial_velocity_min = rise * 0.3
	p.initial_velocity_max = rise * 0.6
	p.damping_min = 0.5
	p.damping_max = 1.0
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.35))
	curve.add_point(Vector2(0.35, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	var mesh := SphereMesh.new()
	mesh.radial_segments = 7
	mesh.rings = 4
	mesh.radius = 0.5
	mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if glowing:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	p.mesh = mesh
	return p


static func _ground(x: float, z: float) -> float:
	return TerrainBuilder.height(x, z)


## A burnt-out car body: no wheels, charred, half sunk in the sand.
static func _car_hulk(st: SurfaceTool, xf: Transform3D, col: Color) -> void:
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 0.55, 0)), Vector3(1.85, 0.75, 4.3), col)
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 1.2, 0.2)), Vector3(1.6, 0.6, 2.2), col)
	for s in [-1.0, 1.0]:
		MeshKit.box(st, xf * Transform3D(Basis(), Vector3(s * 0.81, 1.2, 0.2)), Vector3(0.02, 0.42, 1.9), Color("120d0e"))
		MeshKit.box(st, xf * Transform3D(Basis(), Vector3(s * 0.93, 0.5, -1.3)), Vector3(0.02, 0.5, 0.8), CHAR_RUST)
	MeshKit.box(st, xf * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 1.15, -1.0)), Vector3(1.5, 0.02, 0.8), Color("120d0e"))


static func _wrecks(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var spots := [[40.0, 1, 0.0], [-25.0, -1, PI], [-115.0, 1, 0.3], [120.0, -1, 0.0], [210.0, 1, PI * 0.5]]
	for w in spots:
		var z: float = w[0]
		var side: float = w[1]
		var p := Route.point(z) + Route.right(z) * side * rng.randf_range(10.5, 16.0)
		p.y = _ground(p.x, p.z) - 0.35
		Solids.add(p.x, p.z, 2.2)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, w[2] + rng.randf_range(-0.15, 0.15)) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
		_car_hulk(st, Transform3D(b, p), CHAR if rng.randf() < 0.6 else CHAR_RUST)
	# A family car rolled beside the last pole line. Suitcases lead back to the road.
	if Seam.extra>0.:
		var turn := -588.
		var side := Route.right(turn)
		var wreck := Route.point(turn)+side*13.
		wreck.y = _ground(wreck.x,wreck.z)+1.12
		_car_hulk(st,Transform3D(Basis(Vector3.UP,.57)*Basis(Vector3.BACK,2.87),wreck),CHAR_RUST)
		Solids.add(wreck.x,wreck.z,2.35)
		for j in 5:
			var bag := Route.point(turn+3.6+j*1.8)+side*(7.4+.93*cos(j*2.))
			bag.y = _ground(bag.x,bag.z)+.156
			var frame := Transform3D(Basis(Vector3.UP,j*1.77),bag)
			MeshKit.box(st,frame,Vector3(.84,.32,.54),Color("b17b45") if j%2 else Color("507374"))
			for x: float in [-.24,.24]:
				MeshKit.box(st,frame.translated_local(Vector3(x,0,0)),Vector3(.064,.339,.56),Color("462e2a"))
			MeshKit.beam(st,frame*Vector3(-.11,.18,0),frame*Vector3(.11,.18,0),.05,CHROME)
	# Tyre piles and a spike barricade on the shoulder.
	for z in [-55.0, 25.0]:
		var c := Route.point(z) - Route.right(z) * 9.5
		Solids.add(c.x, c.z, 2.0)
		for k in 6:
			var tp := c + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5))
			MeshKit.cylinder(st, Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), Vector3(tp.x, _ground(tp.x, tp.z) + (k % 3) * 0.32, tp.z)), 0.5, 0.5, 0.32, 10, TYRE)
	var bz := -100.0
	for k in 9:
		var z := bz - k * 2.4
		var p := Route.point(z) + Route.right(z) * 8.2
		p.y = _ground(p.x, p.z)
		Solids.add(p.x, p.z, 0.7)
		var f := Route.forward(z)
		MeshKit.beam(st, p + Vector3(0, 0.1, 0), p + Vector3(0, 1.9, 0) - Route.right(z) * 1.1 + f * 0.3, 0.12, Color("5b4131"))
		MeshKit.beam(st, p + Vector3(0, 0.1, 0), p + Vector3(0, 1.9, 0) - Route.right(z) * 1.1 - f * 0.3, 0.12, Color("5b4131"))
		MeshKit.cylinder(st, Transform3D(Basis.looking_at(-Route.right(z), Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5), p + Vector3(0, 1.5, 0) - Route.right(z) * 0.8), 0.06, 0.0, 0.7, 4, CHROME)


## A Picker totem: a car body impaled on a pole over a pile of tyres.
static func _totem(st: SurfaceTool, base: Vector3) -> void:
	base.y = _ground(base.x, base.z) - 0.3
	Solids.add(base.x, base.z, 1.9)
	MeshKit.cylinder(st, Transform3D(Basis(Vector3.BACK, 0.06), base), 0.25, 0.2, 12.0, 6, Color("5b4131"))
	var top := Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 1.1) * Basis(Vector3.BACK, 0.3), base + Vector3(0.6, 11.2, 0))
	_car_hulk(st, top * Transform3D(Basis(), Vector3(0, -0.6, 0)), CHAR_RUST)
	for k in 7:
		var a := TAU * k / 7.0
		MeshKit.cylinder(st, Transform3D(Basis(Vector3.RIGHT, 0.2 * sin(a)), base + Vector3(cos(a) * 1.3, (k % 2) * 0.35, sin(a) * 1.3)), 0.55, 0.55, 0.34, 10, TYRE)
	for k in 4:
		var y := 6.0 + k * 1.2
		var p := base + Vector3(0.45 * 0.06 * y, y, 0)
		MeshKit.tri(st, p, p + Vector3(0, -0.5, 0), p + Vector3(0.3, -0.4, 1.4), Color("c8392b"), Vector3.LEFT)
		MeshKit.tri(st, p, p + Vector3(0, -0.5, 0), p + Vector3(0.3, -0.4, 1.4), Color("c8392b"), Vector3.RIGHT)
	for k in 3:
		var y := 3.0 + k * 1.6
		MeshKit.cylinder(st, Transform3D(Basis(Vector3.BACK, PI * 0.5), base + Vector3(-0.27 + 0.06 * y, y, 0)), 0.32, 0.32, 0.03, 10, CHROME)


## Something enormous died across this road. It lies slumped to one side,
## ribs leaning and snapped, sand drifted up its flank. The Pickers hung
## tyres and chains on it.
static func _ribcage(st: SurfaceTool, z0: float, z1: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var n := 8
	var spine: Array[Vector3] = []
	for i in n:
		var z := lerpf(z0, z1, float(i) / (n - 1)) + rng.randf_range(-1.0, 1.0)
		var c := Route.point(z)
		var right := Route.right(z)
		var fwd := Route.forward(z)
		var arch := 1.0 - absf(i - 3.5) / 3.5
		# The carcass slumped onto its left side: the spine sits off-centre and low.
		var top := c + right * (2.5 + arch) + Vector3(0, 11.0 + arch * 4.5 + rng.randf_range(-0.5, 0.5), 0)
		spine.append(top)
		for s: float in [-1.0, 1.0]:
			if s < 0.0 and i == 6:
				continue  # One rib missing entirely.
			var reach := (13.5 if s > 0.0 else 18.0) * rng.randf_range(0.85, 1.05) * (0.8 + 0.2 * arch)
			var lean := rng.randf_range(-0.25, 0.25)
			var broken := (rng.randf() < 0.35 and i != 0) or (s > 0.0 and i == 4)
			var segs := 10
			var last := rng.randi_range(4, 6) if broken else segs
			var prev := top + right * s * 0.9
			var r_prev := 1.15
			for k in range(1, last + 1):
				var t := float(k) / segs
				# Bows out, sweeps down and back, tip curling in a little.
				var out := sin(t * PI * 0.6) / sin(PI * 0.6) * reach
				var p := top + right * s * (out - 0.9 * (1.0 - t))
				p.y = top.y * (1.0 - pow(t, 1.35)) + c.y - 1.0 * t
				p += fwd * (t * t * (5.0 + lean * 8.0) + lean * 2.0 * t)
				var r := lerpf(1.15, 0.22, pow(t, 0.8))
				var col := BONE if (k + i) % 3 != 0 else BONE_SHADE
				if t > 0.75:
					col = BONE_DIRT
				MeshKit.limb(st, prev, p, r_prev, r, 6, col)
				if p.y < _ground(p.x, p.z) + 3.5:
					Solids.add(p.x, p.z, r + 0.3)
				prev = p
				r_prev = r
			if broken:
				# Jagged snapped end, and the lost piece lying in the sand below.
				MeshKit.limb(st, prev, prev + (prev - top).normalized() * 1.6 + Vector3(0, -0.6, 0), r_prev, 0.0, 5, BONE_SHADE)
				var g := c + right * s * (reach * 0.8 + 2.0) - fwd * rng.randf_range(-3.0, 3.0)
				g.y = _ground(g.x, g.z) + 0.3
				Solids.add(g.x + fwd.x * 3.0, g.z + fwd.z * 3.0, 1.2)
				MeshKit.limb(st, g, g + fwd * 6.0 + right * s * 2.0 + Vector3(0, 0.9, 0), 0.6, 0.3, 6, BONE_SHADE)
			elif i % 3 == 1:
				# Picker trophies: a chain and a tyre hanging from the rib.
				var hang := top + right * s * reach * 0.6 + Vector3(0, -top.y * 0.2, 0)
				var low := hang + Vector3(0, -3.0 - rng.randf() * 1.5, 0)
				MeshKit.beam(st, hang, low, 0.08, IRON)
				MeshKit.cylinder(st, Transform3D(Basis(Vector3.BACK, PI * 0.5), low + Vector3(0.25, -0.55, 0)), 0.6, 0.6, 0.5, 10, TYRE)
	for i in n - 1:
		MeshKit.limb(st, spine[i], spine[i + 1], 1.35, 1.2, 6, BONE_SHADE)
	for i in n:
		# Vertebrae: a knuckle and a backward-raking spike on each.
		var v := spine[i]
		var fwd := Route.forward(v.z)
		MeshKit.limb(st, v - fwd * 1.0, v + fwd * 1.0, 1.75, 1.6, 6, BONE)
		var spike := v + Vector3(0.8, 3.5 + rng.randf() * 2.0, 0) + fwd * 2.2
		MeshKit.limb(st, v + Vector3(0, 0.9, 0), spike, 0.8, 0.0, 5, BONE if i % 2 == 0 else BONE_SHADE)
	# A collapsed skull under the first arch. The jaw fans out along the shoulder.
	var r := Route.right(z0)
	var aft := -Route.forward(z0)
	var base := Route.point(z0)+r*15.
	base.y = _ground(base.x,base.z)+.9
	MeshKit.limb(st,spine[0],base+Vector3.UP*4.,1.38,2.35,9,BONE_SHADE)
	MeshKit.limb(st,base+Vector3.UP*4.-aft*2.,base+Vector3.UP*4.+aft*3.,3.5,2.4,10,BONE)
	for sign_side: float in [-1.,1.]:
		var socket := base+r*sign_side*2.94+Vector3.UP*4.
		var prev_edge := socket+aft*2.
		for j in range(1,13):
			var angle := j*TAU/12.
			var edge := socket+aft*2.*cos(angle)+Vector3.UP*1.56*sin(angle)
			MeshKit.limb(st,prev_edge,edge,.52,.43,7,BONE)
			prev_edge = edge
		var jaw := base+r*sign_side*2.5
		for j in range(1,13):
			var t := j/12.
			var tip := base+r*sign_side*(2.5*(1.-t)+2.6*sin(PI*t))+aft*t*23.+Vector3.UP*(t*t*1.6-.52*sin(t*PI))
			MeshKit.limb(st,jaw,tip,1.1-t*.72,.99-t*.72,8,BONE_DIRT if j<4 else BONE)
			if j%2==1: Solids.add(tip.x,tip.z,.89)
			jaw = tip
		MeshKit.limb(st,socket,base+aft*20.+Vector3.UP*2.8,1.54,.21,8,BONE_SHADE)
	# Sand drifted against the low flank.
	for i in 5:
		var z := lerpf(z0, z1, i / 4.0)
		var d := Route.point(z) - Route.right(z) * 19.0
		d.y = _ground(d.x, d.z) - 1.2
		Solids.add(d.x, d.z, 4.5)
		MeshKit.cylinder(st, Transform3D(Basis(Vector3.UP, i * 1.3), d), 6.5, 2.5, 2.6, 7, Color("e9c792"))
	_skull(st, z0)


## The skull, half buried beside the road, jaw open.
static func _skull(st: SurfaceTool, z0: float) -> void:
	var sz := z0 + 13.0
	var sp := Route.point(sz) - Route.right(sz) * 15.0
	sp.y = _ground(sp.x, sp.z) - 1.0
	Solids.add(sp.x, sp.z, 4.5)
	# Snout toward the road and the oncoming traffic.
	var sk := Transform3D(Basis(Vector3.UP, -2.2) * Basis(Vector3.BACK, 0.3) * Basis(Vector3.RIGHT, -0.12), sp)
	# Cranium, a long tapered snout, and an open lower jaw.
	MeshKit.limb(st, sk * Vector3(0, 1.0, 3.0), sk * Vector3(0, 5.0, 0.0), 4.2, 2.6, 7, BONE)
	MeshKit.limb(st, sk * Vector3(0, 3.6, 0.5), sk * Vector3(0, 2.2, -9.0), 3.0, 1.1, 7, BONE)
	MeshKit.limb(st, sk * Vector3(0, 0.6, 0.5), sk * Vector3(0, -0.4, -8.0), 1.8, 0.7, 6, BONE_SHADE)
	for s in [-1.0, 1.0]:
		# Dark eye sockets and brow ridges.
		MeshKit.limb(st, sk * Vector3(s * 2.2, 4.4, -1.6), sk * Vector3(s * 2.9, 4.2, -2.4), 1.05, 0.9, 6, Color("1b1416"))
		MeshKit.limb(st, sk * Vector3(s * 1.0, 5.6, -1.0), sk * Vector3(s * 3.4, 5.3, -2.2), 0.6, 0.35, 5, BONE_SHADE)
		# Curling horns.
		var h0 := sk * Vector3(s * 2.2, 5.5, 1.0)
		var h1 := sk * Vector3(s * 5.5, 8.0, 2.5)
		var h2 := sk * Vector3(s * 7.0, 11.0, 0.5)
		var h3 := sk * Vector3(s * 6.0, 12.5, -1.5)
		MeshKit.limb(st, h0, h1, 0.9, 0.7, 6, BONE)
		MeshKit.limb(st, h1, h2, 0.7, 0.45, 6, BONE_SHADE)
		MeshKit.limb(st, h2, h3, 0.45, 0.0, 5, BONE)
	for k in 6:
		var z := -2.0 - k * 1.2
		for s in [-1.0, 1.0]:
			var tooth := sk * Vector3(s * (1.2 - k * 0.1), 2.2 - k * 0.08, z)
			MeshKit.limb(st, tooth, tooth + sk.basis * Vector3(0, -1.3, -0.2), 0.3, 0.0, 4, BONE)


## A hauler's truck that didn't make it: tipped in the snow, opened by claws.
static func _frost_wreck(st: SurfaceTool, z: float) -> void:
	var p := Route.point(z) + Route.right(z) * 13.5
	p.y = _ground(p.x, p.z) - 0.2
	Solids.add(p.x, p.z, 3.2)
	var xf := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.FORWARD, PI * 0.5 - 0.12), p + Vector3(0, 1.3, 0))
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 1.6, 0.8)), Vector3(2.5, 2.6, 6.5), Color("2f6e8a"))
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 1.0, -3.4)), Vector3(2.3, 2.0, 2.0), Color("c9c2b5"))
	# Three claw slashes through the box.
	for k in 3:
		var slash := xf * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(1.27, 1.6 + k * 0.55 - 0.55, 0.8 + k * 0.4))
		MeshKit.box(st, slash, Vector3(0.05, 0.22, 4.6), Color("120d0e"))
	MeshKit.box(st, xf * Transform3D(Basis(), Vector3(-1.3, 1.6, 0.8)), Vector3(0.5, 2.7, 6.6), Color("f2f6ff"))
	for k in 5:
		var c := p + Route.right(z) * (-3.0 - k * 1.3) + Vector3(0, 0, k * 0.9)
		MeshKit.box(st, Transform3D(Basis(Vector3.UP, k * 0.7), Vector3(c.x, _ground(c.x, c.z) + 0.2, c.z)), Vector3(0.8, 0.6, 0.8), Color("a07440"))
	# Snapped pines nearby.
	for k in 4:
		var tz := z - 10.0 - k * 7.0
		var tp := Route.point(tz) + Route.right(tz) * (18.0 + k * 4.0)
		tp.y = _ground(tp.x, tp.z)
		MeshKit.cylinder(st, Transform3D(Basis(), tp), 0.45, 0.35, 2.2, 6, Color("4a3328"))
		MeshKit.beam(st, tp + Vector3(0, 2.0, 0), tp + Vector3(5.5, 0.6, 3.0 - k * 2.0), 0.5, Color("4a3328"))
		MeshKit.cylinder(st, Transform3D(Basis(), tp + Vector3(0, 2.1, 0)), 0.5, 0.0, 0.5, 6, Color("f2f6ff"))


## Where the Stilts stand: road z, side (+1 = driver's right), distance from
## the road, size. Each stands at the treeline in a clearing (props.gd keeps
## pines out of STILT_CLEARING metres), watching the road.
const STILT_SPOTS := [
	[-236.0, 1.0, 30.0, 1.15], [-318.0, -1.0, 21.0, 1.35], [-352.0, 1.0, 26.0, 1.2],
	[-418.0, -1.0, 28.0, 1.25], [-505.0, 1.0, 24.0, 1.3], [-600.0, -1.0, 34.0, 1.4]]
# Both the pine clearings and the live actors must use the same positions.
const FIRST_CROSSING := 206.
const DEMO_SPOTS := [[FIRST_CROSSING,-8.4],[265.,-23.],[313.,23.],[233.,Route.ROAD_HALF_WIDTH+.4]]
const STILT_CLEARING := 7.0


static func stilt_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in STILT_SPOTS.size():
		var s: Array = STILT_SPOTS[i]
		var z: float = s[0]-Seam.extra
		var offset: float = s[1]*s[2]
		if Seam.extra>0. and i<DEMO_SPOTS.size():
			z = Seam.boundary()-DEMO_SPOTS[i][0]
			offset = DEMO_SPOTS[i][1]
		var p := Route.point(z) + Route.right(z) * offset
		p.y = _ground(p.x, p.z) - 0.2
		out.append(p)
	return out


static func _stilts(st: SurfaceTool, glow: SurfaceTool) -> void:
	var spots := stilt_positions()
	for i in spots.size():
		var p := spots[i]
		var z: float = STILT_SPOTS[i][0]
		var size: float = STILT_SPOTS[i][3]
		# Turned to watch the road just ahead of where you are.
		var look := Route.point(z + 12.0) - p
		look.y = 0.0
		var xf := Transform3D(Basis.looking_at(look.normalized(), Vector3.UP).scaled(Vector3.ONE * size), p)
		FigureKit.stilt(st, glow, xf, STILT, EYE)


## One extra Stilt as its own node, for staged shots such as the key art.
## It stands at `pos`, `size` times normal height, turned to watch `watch`.
static func stilt_node(pos: Vector3, watch: Vector3, size: float) -> Node3D:
	var glow := MeshKit.begin()
	var look := watch - pos
	look.y = 0.0
	var xf := Transform3D(Basis.looking_at(look.normalized(), Vector3.UP).scaled(Vector3.ONE * size), pos)
	var root := Node3D.new()
	root.name = "StagedStilt"
	var creature := preload("res://game/characters/stilt.gd").new()
	creature.name = "Skeleton"
	creature.transform = xf
	root.add_child(creature)
	for side in [-1.0,1.0]:
		var eye := xf * Transform3D(Basis(Vector3.BACK,side*.25),Vector3(side*.126,10.045,-.881))
		MeshKit.box(glow,eye,Vector3(.142,.057,.049),EYE)
	var g := MeshInstance3D.new()
	g.mesh = MeshKit.finish(glow, MeshKit.glow())
	root.add_child(g)
	return root


static func _forest_eyes(glow: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in 26:
		var z := rng.randf_range(-560.0, -215.0)-Seam.extra
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var p := Route.point(z) + Route.right(z) * side * rng.randf_range(22.0, 48.0)
		p.y = _ground(p.x, p.z) + rng.randf_range(0.6, 1.8)
		var to_road := (Route.point(z) - p)
		to_road.y = 0.0
		var b := Basis.looking_at(to_road.normalized(), Vector3.UP)
		for s in [-1.0, 1.0]:
			MeshKit.box(glow, Transform3D(b, p + b * Vector3(s * 0.13, 0, 0)), Vector3(0.14, 0.08, 0.05), EYE)


## Scavenger birds ("Skimmers") circling over trouble.
static func _skimmers(center: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Skimmers"
	root.position = center
	var st := MeshKit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(14.0, 26.0)
		var p := Vector3(cos(a) * r, rng.randf_range(-6.0, 6.0), sin(a) * r)
		# Fly tangentially, banked into the turn.
		var fwd := Vector3(-sin(a), 0, cos(a))
		var b := Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.FORWARD, -0.35)
		var col := Color("231a1c")
		MeshKit.box(st, Transform3D(b, p), Vector3(0.35, 0.3, 1.3), col)
		for s in [-1.0, 1.0]:
			MeshKit.box(st, Transform3D(b * Basis(Vector3.FORWARD, s * 0.25), p + b * Vector3(s * 1.3, 0.25, 0.1)), Vector3(2.4, 0.06, 0.75), col)
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.finish(st)
	root.add_child(mi)
	return root
