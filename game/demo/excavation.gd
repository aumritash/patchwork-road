extends RefCounted
## Refine only triangles touched by the stamp. UV2.x preserves the undisturbed
## elevation, including the camber and the gap between asphalt and soil.
const Ground := preload("res://game/demo/ground.gd")
var surfaces:Array[MeshInstance3D] = []
var world
var stamps:Dictionary
var centre:Vector2
var radius:float
var verts:PackedVector3Array
var normals:PackedVector3Array
var uv:PackedVector2Array
var rest:PackedVector2Array
var indices:PackedInt32Array
var is_road:bool
var updated:PackedByteArray

func setup(scene) -> void:
	world = scene
	for child in scene.get_children():
		if not child.has_meta("deformable_ground"): continue
		surfaces.append(child)
		for strip in child.get_children():
			if strip.has_meta("deformable_ground"): surfaces.append(strip)

func dig(p:Vector3,r:float,depth:float) -> void:
	centre = Vector2(p.x,p.z)
	radius = r
	Ground.stamp(Vector4(p.x,p.z,r,depth))
	for mi in surfaces:
		var box := mi.get_aabb().grow(r)
		if p.z<box.position.z or p.z>box.end.z or p.x<box.position.x or p.x>box.end.x: continue
		var worker = get_script().new()
		worker.centre = centre
		worker.radius = r
		worker.stamps = Ground.cuts.duplicate(true)
		world.impacts.flush(mi.get_instance_id())
		var arr := mi.mesh.surface_get_arrays(0)
		world.impacts.submit(mi,worker._cut.bind(arr),_commit.bind(mi,arr,worker))
	world._tile_center = Vector3(INF,0,INF)
	for key:Vector2i in world.impacts.tiles.keys():
		var tile:Dictionary = world.impacts.tiles[key]
		var body:StaticBody3D = tile.body
		if body.position.distance_to(p)>24.+r: continue
		var shape:HeightMapShape3D = body.get_child(0).shape
		var data := shape.map_data
		for j in shape.map_depth:
			for i in shape.map_width:
				data[j*shape.map_width+i] = Ground.height(key.x*24+i,key.y*24+j)
		shape.map_data = data

func _near(a:Vector3,b:Vector3,c:Vector3) -> bool:
	return minf(a.x,minf(b.x,c.x))<=centre.x+radius and maxf(a.x,maxf(b.x,c.x))>=centre.x-radius and minf(a.z,minf(b.z,c.z))<=centre.y+radius and maxf(a.z,maxf(b.z,c.z))>=centre.y-radius

func _cut(arr:Array) -> void:
	verts = arr[Mesh.ARRAY_VERTEX]
	normals = arr[Mesh.ARRAY_NORMAL]
	is_road = arr[Mesh.ARRAY_TEX_UV]!=null
	uv = arr[Mesh.ARRAY_TEX_UV] if is_road else PackedVector2Array()
	rest = arr[Mesh.ARRAY_TEX_UV2] if arr[Mesh.ARRAY_TEX_UV2]!=null else PackedVector2Array()
	if rest.is_empty():
		rest.resize(verts.size())
		for i in verts.size(): rest[i] = Vector2(verts[i].y,0)
	updated = PackedByteArray()
	updated.resize(verts.size())
	var old:PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	indices = PackedInt32Array()
	var plain := old.is_empty()
	for i in range(0,verts.size() if plain else old.size(),3):
		var a := i if plain else old[i]
		var b := i+1 if plain else old[i+1]
		var c := i+2 if plain else old[i+2]
		if _near(verts[a],verts[b],verts[c]): _refine(a,b,c)
		else:
			indices.append(a)
			indices.append(b)
			indices.append(c)
	arr[Mesh.ARRAY_TANGENT] = null
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV2] = rest
	arr[Mesh.ARRAY_INDEX] = indices
	if is_road: arr[Mesh.ARRAY_TEX_UV] = uv

func _commit(mi:MeshInstance3D,arr:Array,_worker:RefCounted) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	mesh.surface_set_material(0,mi.mesh.surface_get_material(0))
	mi.mesh = mesh

func _mid(a:int,b:int) -> int:
	var i := verts.size()
	verts.append((verts[a]+verts[b])*.5)
	updated.append(0)
	normals.append(normals[a])
	rest.append((rest[a]+rest[b])*.5)
	if is_road: uv.append((uv[a]+uv[b])*.5)
	return i

func _refine(a:int,b:int,c:int) -> void:
	var x := verts[a]
	var y := verts[b]
	var z := verts[c]
	var ab := Vector2(x.x-y.x,x.z-y.z).length_squared()
	var bc := Vector2(y.x-z.x,y.z-z.z).length_squared()
	var ca := Vector2(z.x-x.x,z.z-x.z).length_squared()
	var span := clampf(radius*.182,.165,.44)
	if maxf(ab,maxf(bc,ca))>span*span and _near(x,y,z):
		if ab>=bc and ab>=ca:
			var m := _mid(a,b)
			_refine(a,m,c)
			_refine(m,b,c)
		elif bc>=ca:
			var m := _mid(b,c)
			_refine(b,m,a)
			_refine(m,c,a)
		else:
			var m := _mid(c,a)
			_refine(c,m,b)
			_refine(m,a,b)
		return
	for i in [a,b,c]:
		indices.append(i)
		if updated[i]: continue
		updated[i] = 1
		var p := verts[i]
		var d := Ground.sample_cuts(stamps,p.x,p.z)
		p.y = rest[i].x+d
		verts[i] = p
		rest[i] = Vector2(rest[i].x,minf(1.,absf(d)*7.))
	var n := (verts[c]-verts[a]).cross(verts[b]-verts[a]).normalized()
	if n.y<0.: n = -n
	normals[a] = n
	normals[b] = n
	normals[c] = n
