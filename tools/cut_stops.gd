extends SceneTree
## Clip the original coloured triangles against structural bays. Bake once.
var batches := {}
var planes := []
func _initialize():
	for id in ["motor_court","ticket_office","gatehouse","water_tower"]:
		var src:Node3D = load("res://assets/models/"+id+".glb").instantiate()
		var part:MeshInstance3D = src if src is MeshInstance3D else src.find_children("*","MeshInstance3D",true,false)[0]
		var data := part.mesh.surface_get_arrays(0)
		var ids:PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var rooms:bool = id=="motor_court"
		planes = [[-4.16,-2.08,0.,2.08,4.16] if rooms else [-.79,.79],[1.46,2.91] if rooms else [1.38,2.72,3.68],[-.43,2.48] if rooms else [0.]]
		if id=="gatehouse": planes = [[-.8,.8,2.1],[1.32,2.69,3.49],[0.]]
		if id=="water_tower": planes = [[0.],[2.81,5.56,8.12,10.7,13.05],[0.]]
		batches.clear()
		for i in range(0,ids.size(),3):
			var poly := []
			for k in 3:
				var j := ids[i+k]
				poly.append([data[Mesh.ARRAY_VERTEX][j],data[Mesh.ARRAY_NORMAL][j],data[Mesh.ARRAY_COLOR][j]])
			cut(poly,0,Vector3i.ZERO)
		var building := Node3D.new()
		building.name = id
		building.set_meta("structure",id)
		for cell:Vector3i in batches:
			var m := MeshInstance3D.new()
			m.mesh = batches[cell].commit()
			m.mesh.surface_set_material(0,part.mesh.surface_get_material(0))
			m.name = "Bay_%d_%d_%d"%[cell.x,cell.y,cell.z]
			m.set_meta("cell",cell)
			building.add_child(m)
			m.owner = building
		var packed := PackedScene.new()
		packed.pack(building)
		var err := ResourceSaver.save(packed,"res://assets/models/"+id+"_bays.scn",ResourceSaver.FLAG_COMPRESS)
		print(id," ",batches.size()," sections ",error_string(err))
		src.free()
		building.free()
	quit()

func cut(polygon:Array,axis:int,cell:Vector3i):
	if polygon.size()<3: return
	if axis==3:
		for i in range(1,polygon.size()-1):
			var a:Vector3 = polygon[0][0]
			if (polygon[i][0]-a).cross(polygon[i+1][0]-a).length_squared()<.00000000001: continue
			if not batches.has(cell):
				var batch := SurfaceTool.new()
				batch.begin(Mesh.PRIMITIVE_TRIANGLES)
				batches[cell] = batch
			var st:SurfaceTool = batches[cell]
			for j in [0,i,i+1]:
				st.set_normal(polygon[j][1])
				st.set_color(polygon[j][2])
				st.add_vertex(polygon[j][0])
		return
	var remaining := polygon
	for boundary:float in planes[axis]:
		var lo := []
		var hi := []
		for i in remaining.size():
			var p:Array = remaining[i-1]
			var q:Array = remaining[i]
			var a:float = p[0][axis]-boundary
			var b:float = q[0][axis]-boundary
			if (a<0.)!=(b<0.):
				var t := a/(a-b)
				var seam := [p[0].lerp(q[0],t),p[1].lerp(q[1],t).normalized(),p[2].lerp(q[2],t)]
				lo.append(seam)
				hi.append(seam)
			if b<0.: lo.append(q)
			else: hi.append(q)
		cut(lo,axis+1,cell)
		if hi.size()<3: return
		cell[axis] += 1
		remaining = hi
	cut(remaining,axis+1,cell)
