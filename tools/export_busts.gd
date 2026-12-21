extends SceneTree
## Editable head meshes. Use standard materials so the files open outside Godot.
func _initialize():
	call_deferred("_go")

func _go():
	var folder := ProjectSettings.globalize_path("res://out/Foundry-portraits/")
	DirAccess.make_dir_recursive_absolute(folder)
	for role in ["DOT","WREN","WALLY"]:
		var actor = preload("res://game/characters/road_actor.gd").new(role,"stand")
		root.add_child(actor)
		var bust := Node3D.new()
		bust.name = role
		root.add_child(bust)
		var ink := StandardMaterial3D.new()
		ink.albedo_texture = actor.face_paint.get_shader_parameter("sheet")
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		var cloth := StandardMaterial3D.new()
		cloth.vertex_color_use_as_albedo = true
		cloth.vertex_color_is_srgb = true
		for part:MeshInstance3D in actor.head.find_children("*","MeshInstance3D",true,false):
			if not part.visible or not part.mesh: continue
			var copy := MeshInstance3D.new()
			copy.mesh = part.mesh.duplicate()
			copy.transform = actor.head.global_transform.affine_inverse()*part.global_transform
			for i in copy.mesh.get_surface_count():
				copy.mesh.surface_set_material(i,ink if part==actor.jaw else cloth)
			copy.name = "Face" if part==actor.jaw else "Detail"
			bust.add_child(copy,true)
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var err := doc.append_from_scene(bust,state)
		if err==OK: err = doc.write_to_filesystem(state,folder+role+".glb")
		print(role," export ",error_string(err))
		bust.free()
		actor.free()
		if err!=OK:
			quit(1)
			return
	quit()
