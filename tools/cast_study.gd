extends SceneTree
## Render gameplay meshes with a common focal length, key, fill and rim.
func _initialize() -> void:
	call_deferred("render")

func render() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	root.size = Vector2i(1440,680)
	root.msaa_3d = Viewport.MSAA_4X
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("14272b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f3e6d8")
	env.ambient_light_energy = .52
	root.world_3d.environment = env
	for spec in [[Vector3(2,3,-3),"ffe6cb",1.1],[Vector3(-1,1,2),"ffae6a",1.8],[Vector3(-3,1,-1),"b2dbff",.44]]:
		var lamp := DirectionalLight3D.new()
		stage.add_child(lamp)
		lamp.look_at(-spec[0])
		lamp.light_energy = spec[2]
		lamp.light_color = Color(spec[1])
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var full := "full" in OS.get_cmdline_user_args()
	cam.size = 2.13 if full else .79
	cam.position = Vector3(0, .923 if full else 1.388,-3)
	cam.look_at(Vector3(0, .923 if full else 1.388,0))
	var seated := "seated" in OS.get_cmdline_user_args()
	var cast := []
	for i in 3:
		var actor = preload("res://game/characters/road_actor.gd").new(["DOT","WREN","WALLY"][i],["drive","sit","sit"][i] if seated else "stand")
		stage.add_child(actor)
		actor.position.x = (1-i)*(1.24 if full else .55)
		actor.position.y = ([.39,.825,.825][i] if seated else .012) if full else -.05
		cast.append(actor)
		for j in (0 if full and not seated else 12): actor.perform(.016,false,actor.global_position+Vector3(0,1.59,-2),Vector2.ZERO)
	for n in 4:
		for i in 3:
			var a = cast[i]
			a.rotation.y = [0.,.76,1.48,PI if full else 0.][n]
			if not seated: a.spine.rotation = Vector3.ZERO
			a.head.rotation = Vector3.ZERO
			if n==3 and not full:
				a.jaw.pose(1.,Vector2(.7,.08))
				a.face_paint.set_shader_parameter("expression",Vector4(.35,7.,0.,22.))
		for k in 3: await process_frame
		await RenderingServer.frame_post_draw
		var tag := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else "cast"
		root.get_texture().get_image().save_png("res://out/%s%d.png"%[tag,n])
	quit()
