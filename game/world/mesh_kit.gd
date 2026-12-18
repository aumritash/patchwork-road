extends RefCounted
## Flat-shaded, vertex-coloured low-poly shapes. The van and every prop are
## built from these, then restyled by the ink post-process, so no textures
## or modelling software are needed.

static var _toon: StandardMaterial3D
static var _glow: StandardMaterial3D


## Shared toon material: colour comes from the vertices.
static func toon() -> StandardMaterial3D:
	if _toon == null:
		_toon = StandardMaterial3D.new()
		_toon.vertex_color_use_as_albedo = true
		_toon.vertex_color_is_srgb = true
		_toon.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		_toon.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_toon.roughness = 1.0
	return _toon


## Unlit vertex colour, for things that glow (Seam thread, lamps).
static func glow() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.vertex_color_use_as_albedo = true
		_glow.vertex_color_is_srgb = true
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _glow


static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func finish(st: SurfaceTool, material: Material = null) -> ArrayMesh:
	var mesh := st.commit()
	if mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, material if material != null else toon())
	return mesh


## One triangle whose front face points along `facing`. Winding is fixed up
## here, so shape code only has to say which way is "out".
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, facing: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	if n.dot(facing) < 0.0:
		n = -n
		var tmp := b
		b = c
		c = tmp
	# Godot treats clockwise triangles as front-facing.
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)


## Four corners in cyclic order.
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, facing: Vector3) -> void:
	tri(st, a, b, c, col, facing)
	tri(st, a, c, d, col, facing)


## Box centred on xf.origin.
static func box(st: SurfaceTool, xf: Transform3D, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var c: Array[Vector3] = []
	for i in 8:
		c.append(xf * Vector3(
				h.x if i & 1 else -h.x,
				h.y if i & 2 else -h.y,
				h.z if i & 4 else -h.z))
	var faces := [
		[0, 1, 3, 2, Vector3.FORWARD], [4, 5, 7, 6, Vector3.BACK],
		[0, 2, 6, 4, Vector3.LEFT], [1, 3, 7, 5, Vector3.RIGHT],
		[0, 1, 5, 4, Vector3.DOWN], [2, 3, 7, 6, Vector3.UP],
	]
	for f in faces:
		quad(st, c[f[0]], c[f[1]], c[f[2]], c[f[3]], col, xf.basis * f[4])


## Box spanning two points (used for wires, rails and struts).
static func beam(st: SurfaceTool, from: Vector3, to: Vector3, thickness: float, col: Color) -> void:
	var d := to - from
	if d.length() < 0.001:
		return
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var xf := Transform3D(Basis.looking_at(d, up), (from + to) * 0.5)
	box(st, xf, Vector3(thickness, thickness, d.length()), col)


## Tapered round limb from `from` (radius r0) to `to` (radius r1). Reads as
## bone, branch or leg where a square beam would read as a plank.
static func limb(st: SurfaceTool, from: Vector3, to: Vector3, r0: float, r1: float, sides: int, col: Color) -> void:
	var d := to - from
	if d.length() < 0.001:
		return
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	cylinder(st, Transform3D(Basis(x, y * d.length(), z), from), r0, r1, 1.0, sides, col)


## Cylinder or cone along local +Y, base centred on xf.origin.
static func cylinder(st: SurfaceTool, xf: Transform3D, r0: float, r1: float, h: float, sides: int, col: Color, cap_col: Variant = null) -> void:
	var top_col: Color = col if cap_col == null else cap_col
	var base := xf * Vector3.ZERO
	var top := xf * Vector3(0.0, h, 0.0)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var b0 := xf * (d0 * r0)
		var b1 := xf * (d1 * r0)
		var out := xf.basis * (d0 + d1)
		tri(st, base, b0, b1, col, xf.basis * Vector3.DOWN)
		if r1 > 0.001:
			var t0 := xf * (d0 * r1 + Vector3(0.0, h, 0.0))
			var t1 := xf * (d1 * r1 + Vector3(0.0, h, 0.0))
			quad(st, b0, b1, t1, t0, col, out)
			tri(st, top, t0, t1, top_col, xf.basis * Vector3.UP)
		else:
			tri(st, b0, b1, top, col, out)


## A side profile (x = forward, y = up) extruded `width` across local X.
## Local forward is -Z, as everywhere in Godot.
static func extrude(st: SurfaceTool, xf: Transform3D, profile: PackedVector2Array, width: float, col: Color) -> void:
	var pts := profile.duplicate()
	var area := 0.0
	for i in pts.size():
		var p0 := pts[i]
		var p1 := pts[(i + 1) % pts.size()]
		area += p0.x * p1.y - p1.x * p0.y
	if area < 0.0:
		pts.reverse()
	var hw := width * 0.5
	var idx := Geometry2D.triangulate_polygon(pts)
	for k in range(0, idx.size(), 3):
		for s in [-1.0, 1.0]:
			tri(st, _p3(xf, pts[idx[k]], hw * s), _p3(xf, pts[idx[k + 1]], hw * s),
					_p3(xf, pts[idx[k + 2]], hw * s), col, xf.basis * Vector3(s, 0.0, 0.0))
	for i in pts.size():
		var p0 := pts[i]
		var p1 := pts[(i + 1) % pts.size()]
		var e := p1 - p0
		var out := xf.basis * Vector3(0.0, -e.x, -e.y)
		quad(st, _p3(xf, p0, -hw), _p3(xf, p1, -hw), _p3(xf, p1, hw), _p3(xf, p0, hw), col, out)


static func _p3(xf: Transform3D, p: Vector2, x: float) -> Vector3:
	return xf * Vector3(x, p.y, -p.x)
