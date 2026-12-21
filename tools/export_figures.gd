extends SceneTree
## Art exchange copy. Preserve the articulation hierarchy, diffuse texture
## and six facial poses without depending on a Godot shader or controller.
var ink:StandardMaterial3D
var cloth:StandardMaterial3D
var actor
func _initialize():
	call_deferred("_go")

func copy_tree(source:Node3D,parent:Node3D):
	for child in source.get_children():
		if not child is Node3D or not child.visible: continue
		var copy:Node3D
		if child is MeshInstance3D:
			if not child.mesh: continue
			var m := MeshInstance3D.new()
			m.mesh = child.mesh.duplicate()
			for i in m.mesh.get_surface_count(): m.mesh.surface_set_material(i,ink if child==actor.jaw else cloth)
			copy = m
		else: copy = Node3D.new()
		copy.transform = child.transform
		copy.name = child.name
		if child==actor.jaw: copy.name = "Face"
		if child==actor.head: copy.name = "Head"
		if child==actor.spine: copy.name = "Spine"
		if child is BoneAttachment3D: copy.name = child.bone_name
		for pair in [[actor.arms,"Shoulder"],[actor.elbows,"Elbow"],[actor.wrists,"Wrist"]]:
			if child in pair[0]: copy.name = pair[1]+("_L" if pair[0].find(child)==0 else "_R")
		parent.add_child(copy,true)
		copy_tree(child,copy)

func _go():
	var folder := ProjectSettings.globalize_path("res://out/Forge-figures/")
	DirAccess.make_dir_recursive_absolute(folder)
	for role in ["DOT","WREN","WALLY"]:
		actor = preload("res://game/characters/road_actor.gd").new(role,"stand")
		root.add_child(actor)
		await process_frame
		var figure := Node3D.new()
		figure.name = role
		root.add_child(figure)
		figure.scale = actor.scale
		ink = StandardMaterial3D.new()
		ink.albedo_texture = actor.face_paint.get_shader_parameter("sheet")
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth = StandardMaterial3D.new()
		cloth.vertex_color_use_as_albedo = true
		cloth.vertex_color_is_srgb = true
		copy_tree(actor,figure)
		for side in ["-1","1"]:
			var thigh := figure.find_child("Hip"+side,true,false)
			var shin := figure.find_child("Knee"+side,true,false)
			var foot := figure.find_child("Boot"+side,true,false)
			foot.reparent(shin,true)
			shin.reparent(thigh,true)
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var err := doc.append_from_scene(figure,state)
		if err==OK: err = doc.write_to_filesystem(state,folder+role+".glb")
		print(role," export ",error_string(err))
		figure.free()
		actor.free()
		if err!=OK:
			quit(1)
			return
	quit()
