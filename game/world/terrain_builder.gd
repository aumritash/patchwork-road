extends RefCounted
## Generates the ground and the road. Sunbleach is long dune ridges,
## Frostwood is rolling hills; both flatten out into a corridor around the road.

const Seam := preload("res://game/world/seam.gd")
const Route := preload("res://game/world/route.gd")
const TERRAIN_SHADER := preload("res://game/shaders/terrain.gdshader")
const ROAD_SHADER := preload("res://game/shaders/road.gdshader")

const ROAD_HALF_WIDTH := Route.ROAD_HALF_WIDTH
const ROAD_Y := 0.03

static var _dune: FastNoiseLite
static var _hill: FastNoiseLite


static func _init_noise() -> void:
	if _dune != null:
		return
	_dune = FastNoiseLite.new()
	_dune.seed = 7
	_dune.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_dune.frequency = 0.009
	_dune.fractal_octaves = 2
	_hill = FastNoiseLite.new()
	_hill.seed = 11
	_hill.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_hill.frequency = 0.006
	_hill.fractal_octaves = 4


## Ground height at a point. Props use this to sit on the ground.
static func height(x: float, z: float) -> float:
	_init_noise()
	var dx := absf(x - Route.x_at(z))
	var corridor := smoothstep(ROAD_HALF_WIDTH + 4.0, 34.0, dx)
	if z > 517. and z < 694.:
		var shoulder := smoothstep(5.,12.,absf(x-Route.spur_x(z)))
		var pad := smoothstep(3.9,10.,Vector2(x-Route.spur_x(610.)-7.8,z-610.).length())
		corridor *= minf(shoulder,pad)
	if Seam.extra>0. and absf(z-Route.LAST_STOP_Z)<41.:
		corridor *= smoothstep(23.,41.,absf(z-Route.LAST_STOP_Z))
	var spread := 1.0 + dx / 110.0
	var ridge := 1.0 - absf(_dune.get_noise_2d(x * 0.55, z * 1.3))
	var dune := ridge * ridge * 8.0
	var hill := (_hill.get_noise_2d(x, z) * 0.5 + 0.5) * 24.0
	var t := Seam.t(x, z)
	# Plowed snowbanks along both edges of the Frostwood road.
	var bank := exp(-pow((dx - (ROAD_HALF_WIDTH + 2.8)) / 1.6, 2.0)) * 1.1 * t
	return lerpf(dune, hill, t) * corridor * spread + bank - 0.05


static func build_terrain() -> MeshInstance3D:
	var xs := _axis(0.0, 120.0, 4.0, -950.0, 950.0, 1.07, 45.0, 1.25)
	var zs := _axis(-300.0-Seam.extra*.5, 470.0+Seam.extra*.5, 4.0, -1350.0-Seam.extra, 1320.0, 1.07)
	# Extend the playable approach in cullable strips. Share each border row.
	if Seam.extra>0.:
		while zs[-1]>730.: zs.resize(zs.size()-1)
		var land := _strip(xs,zs.slice(0,33))
		for row in range(32,zs.size()-1,32):
			land.add_child(_strip(xs,zs.slice(row,mini(row+33,zs.size()))))
		var edge := zs[-1]
		while edge<6850.:
			var rows := PackedFloat32Array()
			for j in 65: rows.append(edge+j*5.)
			var patch := _strip(xs,rows)
			patch.visibility_range_end = 1350.
			land.add_child(patch)
			edge = rows[-1]
		return land
	return _strip(xs,zs)


static func _strip(xs: PackedFloat32Array,zs: PackedFloat32Array) -> MeshInstance3D:
	var nx := xs.size()
	var nz := zs.size()
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for j in nz:
		for i in nx:
			hs[j * nx + i] = height(xs[i], zs[j])
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	for j in nz - 1:
		for i in nx - 1:
			var p00 := Vector3(xs[i], hs[j * nx + i], zs[j])
			var p10 := Vector3(xs[i + 1], hs[j * nx + i + 1], zs[j])
			var p01 := Vector3(xs[i], hs[(j + 1) * nx + i], zs[j + 1])
			var p11 := Vector3(xs[i + 1], hs[(j + 1) * nx + i + 1], zs[j + 1])
			if (i + j) % 2 == 0:
				_up_tri(verts, norms, p00, p10, p11)
				_up_tri(verts, norms, p00, p11, p01)
			else:
				_up_tri(verts, norms, p00, p10, p01)
				_up_tri(verts, norms, p10, p11, p01)
	var mat := ShaderMaterial.new()
	mat.shader = TERRAIN_SHADER
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.set_meta("deformable_ground",true)
	mi.mesh = _array_mesh(verts, norms, PackedVector2Array(), mat)
	return mi


## `z_start` lets a scene run the road further back than the hook scene needs.
static func build_road(z_start := Route.START_Z) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var step := 2.0
	var z := z_start
	var dist := 0.0
	while z > (Route.END_Z-Seam.extra):
		var z1 := z - step
		var a := Route.point(z) + Vector3(0.0, ROAD_Y, 0.0)
		var b := Route.point(z1) + Vector3(0.0, ROAD_Y, 0.0)
		var ra := Route.right(z) * ROAD_HALF_WIDTH
		var rb := Route.right(z1) * ROAD_HALF_WIDTH
		var d1 := dist + a.distance_to(b)
		var corners := [a - ra, a + ra, b + rb, b - rb]
		var cuv := [Vector2(0, dist), Vector2(1, dist), Vector2(1, d1), Vector2(0, d1)]
		for k in [[0, 1, 2], [0, 2, 3]]:
			# Clockwise as seen from above.
			for idx in [k[0], k[2], k[1]]:
				verts.append(corners[idx])
				norms.append(Vector3.UP)
				uvs.append(cuv[idx])
		dist = d1
		z = z1
	var mat := ShaderMaterial.new()
	mat.shader = ROAD_SHADER
	mat.set_shader_parameter("road_width", 2.0 * ROAD_HALF_WIDTH)
	var mi := MeshInstance3D.new()
	mi.name = "Road"
	mi.set_meta("deformable_ground",true)
	mi.mesh = _array_mesh(verts, norms, uvs, mat)
	return mi


## Grid coordinates: fine spacing near `center`, growing toward the edges.
## Optionally `close_half` metres either side use the finer `close_step`.
static func _axis(center: float, fine_half: float, step: float, lo: float, hi: float, grow: float, close_half := 0.0, close_step := 0.0) -> PackedFloat32Array:
	var vals: Array[float] = [center]
	for dir in [-1.0, 1.0]:
		var v := center
		var s := close_step if close_half > 0.0 else step
		while true:
			v += dir * s
			if close_half > 0.0 and absf(v - center) > close_half:
				s = maxf(s, step)
			if absf(v - center) > fine_half:
				s *= grow
			if v < lo or v > hi:
				break
			vals.append(v)
	vals.sort()
	return PackedFloat32Array(vals)


static func _up_tri(verts: PackedVector3Array, norms: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.y < 0.0:
		n = -n
		var tmp := b
		b = c
		c = tmp
	n = n.normalized()
	verts.append(a)
	verts.append(c)
	verts.append(b)
	for k in 3:
		norms.append(n)


static func _array_mesh(verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, mat: Material) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	if not uvs.is_empty():
		arr[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat)
	return mesh
