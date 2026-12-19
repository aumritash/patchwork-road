extends RefCounted
## Set dressing for the hook scene, all generated: telephone poles, rocks,
## mesas, the beached liner (Port Nowhere), roadside signs, Frostwood pines,
## distant mountains, the Seam's cross-stitches and the upward snow.

const MeshKit := preload("res://game/world/mesh_kit.gd")
const Seam := preload("res://game/world/seam.gd")
const Route := preload("res://game/world/route.gd")
const TerrainBuilder := preload("res://game/world/terrain_builder.gd")
const Threats := preload("res://game/world/threats.gd")
const SNOW_SHADER := preload("res://game/shaders/snow.gdshader")
const Solids := preload("res://game/world/solids.gd")

const SHIP_POS := Vector3(-65.0, -2.0, 152.0)
const SHIP_SCALE := 1.33

const WOOD := Color("5b4131")
const ROCK := Color("c77445")
const ROCK_DARK := Color("a95a36")
const MESA := [Color("d9874d"), Color("b9613b"), Color("e9a867")]
const PINE := Color("1f4d4a")
const TRUNK := Color("4a3328")
const SNOW := Color("f2f6ff")
const MOUNTAIN := Color("6b80b0")
const THREAD := Color("ff2e88")
const INK := Color("1b1416")


static func build_all() -> Node3D:
	var root := Node3D.new()
	root.name = "Props"
	var st := MeshKit.begin()
	_poles_and_wires(st)
	_rocks_and_mesas(st)
	_mountains(st)
	_frost_dressing(st)
	root.add_child(_mesh_node("Scatter", MeshKit.finish(st)))
	root.add_child(_pines())
	root.add_child(_stitches())
	root.add_child(_ship())
	root.add_child(_billboard(-112.0))
	root.add_child(_seam_sign())
	return root


static func make_snow() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "UpwardSnow"
	p.amount = 4500
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(26.0, 9.0, 32.0)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0.6, 1.6, 0.0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.2
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(0.17, 0.17)
	var m := ShaderMaterial.new()
	m.shader = SNOW_SHADER
	m.render_priority = 10
	q.material = m
	p.mesh = q
	return p


static func _mesh_node(node_name: String, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	return mi


static func _ground(x: float, z: float) -> float:
	return TerrainBuilder.height(x, z)


static func _poles_and_wires(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tops: Array = []
	var z := Route.START_Z - 20.0
	while z > (Route.END_Z-Seam.extra) + 20.0:
		var base := Route.point(z) + Route.right(z) * (26. if z>=530. else 8.5)
		base.y = _ground(base.x, base.z) - 0.3
		Solids.add(base.x, base.z, 0.3)
		var basis := Basis.looking_at(Route.forward(z), Vector3.UP)
		basis = basis * Basis(Vector3.FORWARD, rng.randf_range(-0.07, 0.07)) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05))
		var xf := Transform3D(basis, base)
		MeshKit.cylinder(st, xf, 0.2, 0.15, 9.0, 6, WOOD)
		var bar := xf * Transform3D(Basis(), Vector3(0.0, 8.2, 0.0))
		MeshKit.box(st, bar, Vector3(2.6, 0.22, 0.22), WOOD)
		tops.append([bar * Vector3(-1.1, 0.15, 0.0), bar * Vector3(1.1, 0.15, 0.0)])
		z -= 46.0
	for i in tops.size() - 1:
		for w in 2:
			_wire(st, tops[i][w], tops[i + 1][w], 1.3)


static func _wire(st: SurfaceTool, a: Vector3, b: Vector3, sag: float) -> void:
	var segs := 8
	var prev := a
	for k in range(1, segs + 1):
		var t := float(k) / segs
		var p := a.lerp(b, t) - Vector3(0.0, sag * 4.0 * t * (1.0 - t), 0.0)
		MeshKit.beam(st, prev, p, 0.07, INK)
		prev = p


static func _rocks_and_mesas(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in (220+int(Seam.extra/4.)):
		var z := rng.randf_range(-150.0, 700.0) if i<220 else rng.randf_range(Seam.boundary()+18.,-150.)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var x := Route.x_at(z) + side * rng.randf_range(14.0, 300.0)
		if Seam.d(x, z) > -Seam.RAGGED - 4.0:
			continue
		var s := rng.randf_range(0.6, 3.2)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
		b = b * Basis.from_scale(Vector3(s * 1.4, s, s * 1.1))
		if Route.on_spur(x,z,8.) or Vector2(x-Route.spur_x(610.)-7.8,z-610.).length()<6.: continue
		var col: Color = ROCK if rng.randf() < 0.6 else ROCK_DARK
		MeshKit.cylinder(st, Transform3D(b, Vector3(x, _ground(x, z) - s * 0.35, z)), 1.0, 0.55, 1.5, 5, col)
		Solids.add(x, z, s * 1.2)
	var placed := 0
	var tries := 0
	while placed < 18+int(Seam.extra/80.) and tries < 400:
		tries += 1
		var z := rng.randf_range(-60.0-Seam.extra, 720.0)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var x := Route.x_at(z) + side * rng.randf_range(150.0, 620.0)
		if Vector2(x, z).distance_to(Vector2(SHIP_POS.x, SHIP_POS.z)) < 260.0:
			continue
		placed += 1
		var r := rng.randf_range(28.0, 70.0)
		var h := rng.randf_range(30.0, 80.0)
		var rot := Basis(Vector3.UP, rng.randf() * TAU)
		Solids.add(x, z, r)
		var y0 := _ground(x, z) - 8.0
		var band := (h + 8.0) / 3.0
		for k in 3:
			MeshKit.cylinder(st, Transform3D(rot, Vector3(x, y0 + k * band, z)), r, r * 0.93, band, 7, MESA[k])
			r *= 0.93


## Fences, snowy boulders and frozen marker posts so Frostwood isn't empty paper.
static func _frost_dressing(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	# A sagging ranch fence on the left of the road.
	var z := Seam.boundary() - 30.0
	var prev_top: Array = []
	while z > -820.0-Seam.extra:
		var p := Route.point(z) - Route.right(z) * 11.0
		if Seam.d(p.x, p.z) > Seam.RAGGED + 2.0:
			p.y = _ground(p.x, p.z) - 0.2
			var lean := Basis(Vector3.FORWARD, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, rng.randf_range(-0.08, 0.08))
			var xf := Transform3D(lean, p)
			MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 0.75, 0)), Vector3(0.18, 1.5, 0.18), WOOD)
			MeshKit.box(st, xf * Transform3D(Basis(), Vector3(0, 1.55, 0)), Vector3(0.26, 0.12, 0.26), SNOW)
			var tops := [xf * Vector3(0, 1.2, 0), xf * Vector3(0, 0.6, 0)]
			Solids.add(p.x, p.z, 0.3)
			if not prev_top.is_empty() and rng.randf() > 0.08:
				for k in 2:
					MeshKit.beam(st, prev_top[k], tops[k], 0.1, WOOD)
				var mid: Vector3 = (Vector3(prev_top[0]) + Vector3(tops[0])) * 0.5
				Solids.add(mid.x, mid.z, 0.6)
			prev_top = tops
		z -= 4.5
	# Boulders with snow caps.
	for i in 260:
		var bz := rng.randf_range(-950.0-Seam.extra, -150.0-Seam.extra)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var bx := Route.x_at(bz) + side * rng.randf_range(13.0, 220.0)
		if Seam.d(bx, bz) < Seam.RAGGED + 3.0:
			continue
		var s := rng.randf_range(0.5, 2.6)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * 1.3, s * 0.9, s))
		var base := Vector3(bx, _ground(bx, bz) - s * 0.3, bz)
		Solids.add(bx, bz, s * 1.1)
		MeshKit.cylinder(st, Transform3D(b, base), 1.0, 0.6, 1.4, 6, Color("7d8db3"))
		MeshKit.cylinder(st, Transform3D(b, base + b * Vector3(0, 1.38, 0)), 0.64, 0.25, 0.3, 6, SNOW)


static func _mountains(st: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var spots: Array[Vector2] = []
	for i in 20:
		spots.append(Vector2(lerpf(-1100.0, 1100.0, i / 19.0) + rng.randf_range(-50.0, 50.0), rng.randf_range(-1180.0-Seam.extra, -1300.0-Seam.extra)))
	for i in 12:
		var side := 1.0 if i % 2 == 0 else -1.0
		spots.append(Vector2(side * rng.randf_range(650.0, 900.0), rng.randf_range(-450.0-Seam.extra, -1100.0-Seam.extra)))
	for s in spots:
		var r := rng.randf_range(160.0, 280.0)
		var h := rng.randf_range(200.0, 400.0)
		var rot := Basis(Vector3.UP, rng.randf() * TAU)
		var y0 := -20.0
		# Fractured ridgelines with off-centre summits and broken snow lines.
		var center := Vector3(s.x,y0,s.y)
		var summit := center+Vector3(rng.randf_range(-.45,.45)*r,h,0)
		var base: Array[Vector3] = []
		var shoulder: Array[Vector3] = []
		for i in 13:
			var ray := rot * Vector3.RIGHT.rotated(Vector3.UP,i*TAU/13)
			var point := center+ray*r*rng.randf_range(.74,1.36)
			base.append(point)
			shoulder.append(point.lerp(summit,rng.randf_range(.49,.86))+ray*rng.randf_range(-.07,.24)*r)
		for i in 13:
			var outward := base[i]-center
			MeshKit.quad(st,base[i-1],base[i],shoulder[i],shoulder[i-1],MOUNTAIN,outward)
			MeshKit.tri(st,shoulder[i-1],shoulder[i],summit,SNOW,outward+Vector3.UP*r)


## One snowy pine as its own node, for staged shots such as the key art.
static func pine_node(pos: Vector3, size: float, turn: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _pine_mesh()
	m.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), pos)
	return m


static func _pine_mesh() -> ArrayMesh:
	var st := MeshKit.begin()
	MeshKit.cylinder(st, Transform3D(), 0.35, 0.3, 2.0, 5, TRUNK)
	# Shared by the whole forest. Drooping boughs overhang a narrow crown.
	for k in 6:
		var y := 1.2+k*1.19
		var r := 2.65-k*.355
		var crown := Vector3(.12*sin(k),y+2.54,.07)
		for i in 12:
			var a := TAU*i/12.0+k*1.37
			var points: Array[Vector3] = []
			for j in [i,i+1]:
				var rad := r*(1.0 if j%2 else .62)
				points.append(Vector3.RIGHT.rotated(Vector3.UP,a+(j-i)*TAU/12.0)*rad+Vector3.UP*(y+.46*(1-j%2)))
			var facing := points[0]+points[1]-Vector3.UP*y*2
			MeshKit.tri(st,points[0],points[1],crown,PINE,facing)
			MeshKit.tri(st,points[0].lerp(crown,.32)+Vector3.UP*.07,points[1].lerp(crown,.32)+Vector3.UP*.07,crown+Vector3.UP*.07,SNOW,facing)
	return MeshKit.finish(st)


static func _pines() -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var groves := FastNoiseLite.new()
	groves.seed = 4
	groves.frequency = 0.012
	var xfs: Array[Transform3D] = []
	var stilts := Threats.stilt_positions()
	var tries := 0
	while xfs.size() < 2600 and tries < 60000:
		tries += 1
		var z := rng.randf_range(-1250.0-Seam.extra, -130.0-Seam.extra)
		var x := rng.randf_range(-900.0, 900.0)
		if Seam.d(x, z) < Seam.RAGGED + 3.0:
			continue
		var dx := absf(x - Route.x_at(z))
		if dx < 13.0:
			continue
		# Leave a clearing where the road crosses the Seam.
		if dx < 34.0 and Seam.d(x, z) < 45.0:
			continue
		if groves.get_noise_2d(x, z) < -0.1 and rng.randf() < 0.85:
			continue
		var near_stilt := false
		for sp in stilts:
			if Vector2(sp.x - x, sp.z - z).length() < Threats.STILT_CLEARING:
				near_stilt = true
		if near_stilt:
			continue
		var s := rng.randf_range(0.7, 1.6) * (1.0 + dx / 500.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * rng.randf_range(0.9, 1.25), s))
		xfs.append(Transform3D(b, Vector3(x, _ground(x, z) - 0.3, z)))
		Solids.add(x, z, 0.8 * s)
	# Cull whole stands behind the player instead of drawing the entire forest.
	var forest := Node3D.new()
	forest.name = "Pines"
	var mesh := _pine_mesh()
	var stands := {}
	for xf in xfs:
		var cell := Vector2i(floori(xf.origin.x/160.),floori(xf.origin.z/160.))
		if not stands.has(cell): stands[cell] = []
		stands[cell].append(xf)
	for trees: Array in stands.values():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = trees.size()
		for i in trees.size():
			mm.set_instance_transform(i,trees[i])
		var stand := MultiMeshInstance3D.new()
		stand.multimesh = mm
		forest.add_child(stand)
	return forest


## Glowing cross-stitches sewn along the Seam: the world is literally patched together.
static func _stitches() -> MeshInstance3D:
	var st := MeshKit.begin()
	var x := -700.0
	while x < 700.0:
		var c := Vector3(x, 0.0, Seam.z_at(x))
		for s in [-1.0, 1.0]:
			var dir := Vector3(sin(s * 0.75), 0.0, cos(s * 0.75)) * 2.6
			var e0 := c - dir
			var e1 := c + dir
			e0.y = _stitch_y(e0.x, e0.z)
			e1.y = _stitch_y(e1.x, e1.z)
			MeshKit.beam(st, e0, e1, 0.22, THREAD)
		x += 4.6
	return _mesh_node("SeamStitches", MeshKit.finish(st, MeshKit.glow()))


static func _stitch_y(x: float, z: float) -> float:
	var on_road := absf(x - Route.x_at(z)) < TerrainBuilder.ROAD_HALF_WIDTH + 0.5
	return TerrainBuilder.ROAD_Y + 0.12 if on_road else _ground(x, z) + 0.1


## Port Nowhere: a cruise liner the Shuffle dropped in the desert, now the hub town.
static func _ship() -> Node3D:
	var root := Node3D.new()
	root.name = "PortNowhere"
	var st := MeshKit.begin()
	var o := Transform3D()
	var hull_w := 24.0
	MeshKit.extrude(st, o, PackedVector2Array([Vector2(-56, 0), Vector2(50, 0), Vector2(61.2, 7), Vector2(-61.25, 7)]), hull_w, Color("9a3b2a"))
	MeshKit.extrude(st, o, PackedVector2Array([Vector2(-61.25, 7), Vector2(61.2, 7), Vector2(66, 10), Vector2(70, 19), Vector2(-62, 19), Vector2(-62, 8)]), hull_w, Color("22324d"))
	var white := Color("f1ece0")
	var glass := Color("26303f")
	var decks := [[-8.0, 92.0, 22.0, 19.0, 6.0], [-14.0, 74.0, 20.0, 25.0, 5.0], [-18.0, 50.0, 17.0, 30.0, 4.5]]
	for d in decks:
		var u: float = d[0]
		var length: float = d[1]
		var w: float = d[2]
		var y: float = d[3]
		var h: float = d[4]
		MeshKit.box(st, Transform3D(Basis(), Vector3(0, y + h * 0.5, -u)), Vector3(w, h, length), white)
		MeshKit.box(st, Transform3D(Basis(), Vector3(0, y + h * 0.55, -u)), Vector3(w + 0.1, 1.3, length - 4.0), glass)
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 32.0, -10.0)), Vector3(24.0, 4.0, 10.0), white)
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 32.5, -10.0)), Vector3(24.1, 1.4, 9.0), glass)
	var funnel := Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 33.0, 30.0))
	MeshKit.box(st, funnel * Transform3D(Basis(), Vector3(0, 5.0, 0)), Vector3(7.0, 10.0, 11.0), Color("c8392b"))
	MeshKit.box(st, funnel * Transform3D(Basis(), Vector3(0, 10.8, 0)), Vector3(7.2, 1.8, 11.2), INK)
	for k in 8:
		for s in [-1.0, 1.0]:
			var boat := Vector3(s*12.2,25.6,-36.+k*9.5)
			for end: float in [-1.,1.]:
				var davit := boat+Vector3(0,2.24,end*2.2)
				MeshKit.beam(st,davit, davit+Vector3(-2.5*s,-2.,0),.25,INK)
				if k!=2: MeshKit.beam(st,davit,davit+Vector3.DOWN*2.,.079,INK)
			if k==2: continue
			MeshKit.limb(st,boat-Vector3.BACK*2.4,boat+Vector3.BACK*2.4,1.02,1.02,9,Color("e46c28"))
			for end: float in [-1.,1.]:
				MeshKit.limb(st,boat+Vector3.BACK*2.4*end,boat+Vector3.BACK*3.78*end+Vector3.UP*.24,1.02,.15,9,Color("eb8332"))
			MeshKit.box(st,Transform3D(Basis(),boat+Vector3.UP*.68),Vector3(1.71,.42,4.92),white)
	var mast := Vector3(0,49.,-27.)
	MeshKit.limb(st,Vector3(0,31.,-21.),mast,.68,.29,8,INK)
	for level in 3:
		var spar := mast+Vector3(0,-level*3.-1.,level+.4)
		MeshKit.beam(st,spar-Vector3.RIGHT*(level+3.),spar+Vector3.RIGHT*(level+3.),.29,INK)
	for s: float in [-1.,1.]:
		MeshKit.beam(st,mast,Vector3(10.*s,19.,-58.),.13,INK)
		MeshKit.beam(st,mast,Vector3(9.*s,31.,27.),.11,INK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for k in 14:
		var u := rng.randf_range(-55.0, 55.0)
		var len := rng.randf_range(3.0, 9.0)
		MeshKit.box(st, Transform3D(Basis(), Vector3(hull_w * 0.5 + 0.05, 18.0 - len * 0.5, -u)), Vector3(0.1, len, rng.randf_range(0.4, 1.0)), Color("7a2f1f"))
	root.add_child(_mesh_node("Hull", MeshKit.finish(st)))
	var sign_label := _label("PORT NOWHERE", 420, Color("f4e9cf"))
	sign_label.position = Vector3(hull_w * 0.5 + 0.3, 15.2, 6.0)
	sign_label.rotation.y = PI * 0.5
	root.add_child(sign_label)
	root.transform = Transform3D(
			Basis(Vector3.UP, deg_to_rad(-21.0)) * Basis(Vector3.FORWARD, deg_to_rad(9.0)) * Basis(Vector3.RIGHT, deg_to_rad(2.5)) * Basis.from_scale(Vector3.ONE * SHIP_SCALE),
			SHIP_POS)
	var u := -56.0
	while u <= 66.0:
		var c := root.transform * Vector3(0.0, 0.0, -u)
		Solids.add(c.x, c.z, hull_w * 0.5 * SHIP_SCALE)
		u += 8.0
	return root


static func _label(text: String, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = col
	l.outline_size = 0
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.double_sided = false
	return l


static func _billboard(z: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Billboard"
	var st := MeshKit.begin()
	MeshKit.box(st, Transform3D(Basis(), Vector3(-3.2, 3.0, 0.3)), Vector3(0.4, 6.0, 0.4), WOOD)
	MeshKit.box(st, Transform3D(Basis(), Vector3(3.2, 3.0, 0.3)), Vector3(0.4, 6.0, 0.4), WOOD)
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 6.6, 0)), Vector3(10.6, 4.6, 0.3), Color("b8322a"))
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 6.6, 0.05)), Vector3(10.0, 4.0, 0.3), Color("f3e3bf"))
	# Planked back with cross bracing, so it reads as a sign from behind too.
	for k in 4:
		MeshKit.box(st, Transform3D(Basis(), Vector3(0, 4.85 + k * 1.15, -0.2)), Vector3(10.4, 1.05, 0.12), WOOD if k % 2 == 0 else WOOD.darkened(0.15))
	for s in [-1.0, 1.0]:
		MeshKit.beam(st, Vector3(-4.6 * s, 4.5, -0.32), Vector3(4.6 * s, 8.7, -0.32), 0.22, WOOD.darkened(0.3))
	root.add_child(_mesh_node("Board", MeshKit.finish(st)))
	var big := _label("DON'T STOP.", 170, INK)
	big.position = Vector3(0, 7.3, 0.22)
	root.add_child(big)
	var small := _label("PICKER COUNTRY - NO SERVICES", 56, Color("b8322a"))
	small.position = Vector3(0, 5.7, 0.22)
	root.add_child(small)
	var base := Route.point(z) + Route.right(z) * 16.0
	base.y = TerrainBuilder.height(base.x, base.z) - 0.4
	# Face oncoming traffic, angled a little toward the road.
	root.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-20.0)), base)
	for x in [-3.2, 3.2]:
		var post := root.transform * Vector3(x, 0.0, 0.3)
		Solids.add(post.x, post.z, 0.4)
	return root


static func _seam_sign() -> Node3D:
	var root := Node3D.new()
	root.name = "SeamSign"
	var st := MeshKit.begin()
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 1.5, 0)), Vector3(0.16, 3.0, 0.16), Color("8c8c8c"))
	var diamond := Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(0, 3.4, 0.1))
	MeshKit.box(st, diamond, Vector3(1.75, 1.75, 0.08), INK)
	MeshKit.box(st, diamond * Transform3D(Basis(), Vector3(0, 0, 0.03)), Vector3(1.55, 1.55, 0.08), Color("f2c230"))
	root.add_child(_mesh_node("Sign", MeshKit.finish(st)))
	var l := _label("SEAM\nAHEAD", 44, INK)
	l.position = Vector3(0, 3.4, 0.2)
	root.add_child(l)
	var z := Seam.boundary() + 40.0
	var base := Route.point(z) + Route.right(z) * (TerrainBuilder.ROAD_HALF_WIDTH + 1.8)
	base.y = 0.0
	root.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-12.0)), base)
	Solids.add(base.x, base.z, 0.25)
	return root
