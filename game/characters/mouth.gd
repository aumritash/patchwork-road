extends MeshInstance3D
## Curved strips follow the cheeks, with a continuous seam at the corners.
const Kit := preload("res://game/world/mesh_kit.gd")
const PALETTE := ["70332e","8a4039","e1c39f","321921","773338","b76150","853d34"]
const COUNT := 14
var aperture := 0.
var rounding := 0.


func _init(role: String) -> void:
	var base := _surface(.0,.0,role)
	var shapes: Array[Array] = []
	var m := ArrayMesh.new()
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for name_and_pose in [["Open",1.,0.],["Round",.69,1.]]:
		m.add_blend_shape(name_and_pose[0])
		var shape := _surface(name_and_pose[1],name_and_pose[2],role)
		shape[Mesh.ARRAY_COLOR] = null
		shapes.append(shape)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,shapes)
	m.surface_set_material(0,Kit.toon())
	mesh = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _surface(gap: float, purse: float, role: String) -> Array:
	var st := Kit.begin()
	var previous := PackedVector3Array()
	for i in COUNT+1:
		var u := 2.*i/COUNT-1.
		var arch := maxf(.09,1.-u*u)
		var x := u*(.039+.004*gap-.018*purse)
		var z := -.146+6.4*x*x-.006*purse*arch
		if role=="WALLY": z -= .008
		var seam := .032+.0006*u+.0009*u*u
		var top := seam+arch*(.001+.004*gap)
		var bottom := seam-arch*(.001+.015*gap)
		var thick := .005*arch
		var row := PackedVector3Array([
			Vector3(x,top+thick*(1.08-.32*exp(-u*u*40)),z+.003),
			Vector3(x,top+thick*.45,z-.004),
			Vector3(x,top,z-.003),
			Vector3(x,top-arch*(.00001+.0036*gap*(1.-.8*purse)),z-.002),
			Vector3(x,bottom+arch*(.00035+.003*gap),z-.002),
			Vector3(x,bottom,z-.003),
			Vector3(x,bottom-thick*.66,z-.004),
			Vector3(x,bottom-thick*1.18,z+.003)])
		if i>0:
			for k in PALETTE.size():
				# Every pose needs the same triangles, including the closed seam.
				st.set_normal(Vector3(u*.44,0,-1).normalized())
				st.set_color(Color(PALETTE[k]))
				for vertex in [previous[k],row[k+1],row[k],previous[k],previous[k+1],row[k+1]]:
					st.add_vertex(vertex)
		previous = row
	return st.commit_to_arrays()


func pose(dt: float, lips: Vector2) -> void:
	aperture = lerpf(aperture,lips.x,1.-exp(-dt*36.))
	rounding = lerpf(rounding,lips.y,1.-exp(-dt*22.))
	var rounded := minf(rounding,aperture)
	set_blend_shape_value(0,aperture-rounded)
	set_blend_shape_value(1,rounded)
