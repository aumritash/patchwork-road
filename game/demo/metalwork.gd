extends RefCounted
## Plastic deformation in vehicle space. Each vehicle owns its damage. Never
## mutate a shared GLB or the source mesh used for repair.
var queue
var frame:Node3D
var panels:Array[MeshInstance3D] = []
var history:Array[Dictionary] = []
var originals := {}
var truck := false
var changed := 0
var v:PackedVector3Array
var n:PackedVector3Array
var c:PackedColorArray
var idx:PackedInt32Array
var centre:Vector3
var radius:float
var mids := {}
var bounds:Array[Dictionary] = []
var stock:PackedVector3Array

# Divide the debris collision hull lengthwise so a crumpled corner
# affects the next impact without moving the steering or cabin anchors.
func bind_hull(hull:CollisionObject3D,size:Vector3,at:Vector3,sections:int) -> void:
	bounds.clear()
	var slice := Vector3(size.x,size.y,size.z/sections)
	for i in sections:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = slice
		box.margin = .012
		cs.shape = box
		cs.position = at+Vector3.BACK*(i-(sections-1)*.5)*slice.z
		hull.add_child(cs)
		bounds.append({"shape":cs,"rest":cs.position,"size":slice})
	for mark in history: _compress(mark)

func _compress(mark:Dictionary) -> void:
	var loc:Vector3 = mark.at
	var axis:Vector3 = mark.dir
	var k := axis.abs().max_axis_index()
	for segment in bounds:
		var cs:CollisionShape3D = segment.shape
		if not is_instance_valid(cs): continue
		var local := frame.to_local(cs.global_position)
		var diff:float = maxf(0.,absf(local.z-loc.z)-segment.size.z*.5)
		if diff>=mark.span: continue
		var box:BoxShape3D = cs.shape
		var reduction:float = mark.depth*(1.-smoothstep(0.,mark.span,diff))
		reduction = minf(reduction,box.size[k]-segment.size[k]*.66)
		if reduction>0.:
			box.size -= axis.abs()*reduction
			cs.position += axis*reduction*.5

func setup(node:Node3D,heavy:bool,scheduler) -> void:
	queue = scheduler
	frame = node
	truck = heavy
	if node is MeshInstance3D: panels.append(node)
	for m:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		var path := String(node.get_path_to(m)).to_lower()
		if heavy:
			if not ("marge_armour" in path or "frontguard" in path or "bent_guard" in path or "cabin.glb" in path or path.begins_with("cabin/")): continue
		elif m.get_parent()!=node and not ("picker_cage" in path or "kit" in path): continue
		if m.mesh and m.mesh.get_surface_count()==1: panels.append(m)

func repair() -> void:
	for panel in panels:
		if is_instance_valid(panel): queue.flush(panel.get_instance_id(),true)
	for segment in bounds:
		segment.shape.shape.size = segment.size
		segment.shape.position = segment.rest
	for panel in originals:
		if is_instance_valid(panel):
			panel.mesh = originals[panel]
	originals.clear()
	history.clear()

func strike(at:Vector3,force:float) -> void:
	var p := frame.to_local(at)
	var half := Vector3(1.33,1.73,5.83) if truck else Vector3(1.,.78,1.94)
	var mid := Vector3(0,2.14,1.02) if truck else Vector3(0,1.,0)
	var q := (p-mid).clamp(-half,half)
	var k := (q/half).abs().max_axis_index()
	if truck and k==1 and p.y<2.6: k = 0 if absf(q.x/half.x)>absf(q.z/half.z) else 2
	var direction := Vector3.ZERO
	direction[k] = -1. if q[k]>=0 else 1.
	q[k] = -direction[k]*half[k]
	var mark := {"at":mid+q,"dir":direction,"depth":clampf(force*.012,.045,.245),"span":clampf(.58+force*.037,.65,1.49)}
	apply(mark)

func apply(mark:Dictionary,instant:=false) -> void:
	history.append(mark)
	_compress(mark)
	for panel in panels:
		if not is_instance_valid(panel) or not frame.is_ancestor_of(panel) and panel!=frame: continue
		var xf := panel.global_transform.affine_inverse()*frame.global_transform
		centre = xf*Vector3(mark.at)
		radius = mark.span
		if not panel.get_aabb().grow(radius).has_point(centre): continue
		_press(panel,xf.basis*Vector3(mark.dir),mark.depth,instant)

func _mid(a:int,b:int) -> int:
	var key := Vector2i(mini(a,b),maxi(a,b))
	if mids.has(key): return mids[key]
	var i := v.size()
	mids[key] = i
	v.append((v[a]+v[b])*.5)
	stock.append((stock[a]+stock[b])*.5)
	n.append((n[a]+n[b]).normalized())
	c.append(c[a].lerp(c[b],.5))
	return i

func _tri(a:int,b:int,d:int) -> void:
	var x := v[a]
	var y := v[b]
	var z := v[d]
	if AABB(x,Vector3.ZERO).expand(y).expand(z).grow(radius).has_point(centre):
		var ab := x.distance_squared_to(y)
		var bd := y.distance_squared_to(z)
		var da := z.distance_squared_to(x)
		if maxf(ab,maxf(bd,da))>.041:
			if bd>=ab and bd>=da:
				var m := _mid(b,d)
				_tri(b,m,a)
				_tri(m,d,a)
			elif da>=ab:
				var m := _mid(d,a)
				_tri(d,m,b)
				_tri(m,a,b)
			else:
				var m := _mid(a,b)
				_tri(a,m,d)
				_tri(m,b,d)
			return
	idx.append(a)
	idx.append(b)
	idx.append(d)

func _press(panel:MeshInstance3D,axis:Vector3,depth:float,instant:bool) -> void:
	queue.flush(panel.get_instance_id())
	var arr := panel.mesh.surface_get_arrays(0)
	if panel.mesh is BoxMesh:
		var colors := PackedColorArray()
		colors.resize(arr[Mesh.ARRAY_VERTEX].size())
		colors.fill(Color.WHITE)
		arr[Mesh.ARRAY_COLOR] = colors
		arr[Mesh.ARRAY_TEX_UV] = null
		arr[Mesh.ARRAY_TEX_UV2] = null
	if arr[Mesh.ARRAY_COLOR]==null or arr[Mesh.ARRAY_TEX_UV]!=null: return
	var worker = get_script().new()
	worker.centre = centre
	worker.radius = radius
	worker.truck = truck
	worker.stock = panel.mesh.get_meta("stock",arr[Mesh.ARRAY_VERTEX]).duplicate()
	var result := {}
	var solve:Callable = worker._solve.bind(arr,axis,depth,result)
	var finish := _commit.bind(panel,result,instant,worker)
	if instant:
		solve.call()
		finish.call()
	else:
		queue.submit(panel,solve,finish)

func _solve(arr:Array,axis:Vector3,depth:float,result:Dictionary) -> void:
	v = arr[Mesh.ARRAY_VERTEX]
	n = arr[Mesh.ARRAY_NORMAL]
	c = arr[Mesh.ARRAY_COLOR]
	var src:PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	idx = PackedInt32Array()
	mids.clear()
	if src.is_empty():
		for i in range(0,v.size(),3): _tri(i,i+1,i+2)
	else:
		for i in range(0,src.size(),3): _tri(src[i],src[i+1],src[i+2])
	var before := v.duplicate()
	var normals := n.duplicate()
	var count := 0
	for i in v.size():
		var rel := v[i]-centre
		var r := rel.length()/radius
		if r>=1.: continue
		var f := 1.-smoothstep(.035,.89,r)
		var lip := .13*smoothstep(.51,.78,r)*(1.-smoothstep(.78,1.,r))
		var crease := .13*sin(rel.dot(Vector3(16.,25.,12.)))*sin(PI*r)
		var move := depth*(f*(1.+crease)-lip)
		v[i] = stock[i]+(v[i]+axis*move-stock[i]).limit_length(.45 if truck else .53)
		var radial := rel.normalized()
		n[i] = (n[i]+(radial-n[i]*radial.dot(n[i]))*axis.dot(n[i])*depth*sin(PI*r)*1.85/radius).normalized()
		c[i] = c[i].lerp(Color("807668"),.34*f)
		count += 1
	if count==0: return
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	arr[Mesh.ARRAY_TANGENT] = null
	result.merge({"count":count,"arr":arr,"stock":stock,"before":before,"normals":normals})

func _commit(panel:MeshInstance3D,result:Dictionary,instant:bool,_worker:RefCounted) -> void:
	if result.is_empty() or not is_instance_valid(frame): return
	changed += result.count
	if not originals.has(panel): originals[panel] = panel.mesh
	var mesh := ArrayMesh.new()
	var poses:Array[Array] = []
	if not instant:
		mesh.add_blend_shape("Compression")
		mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		var previous := []
		previous.resize(Mesh.ARRAY_MAX)
		previous[Mesh.ARRAY_VERTEX] = result.before
		previous[Mesh.ARRAY_NORMAL] = result.normals
		poses.append(previous)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,result.arr,poses)
	mesh.surface_set_material(0,panel.mesh.surface_get_material(0))
	mesh.set_meta("stock",result.stock)
	panel.mesh = mesh
	if not instant:
		panel.set_blend_shape_value(0,1.)
		var tween := panel.create_tween()
		tween.tween_method(func(t:float):
			if panel.mesh==mesh: panel.set_blend_shape_value(0,t),1.,0.,.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
