extends SceneTree
## Staged start, then a free simulation. Run with -- --start=170
func _initialize():
	call_deferred("_go")

func _go():
	var g = load("res://game/demo/demo.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.marge.speed = 0.
	g.marge.driver = "none"
	g.director.beat = "chase"
	g.pickers.spawn_wave(1,24.)
	var b = g.pickers.buggies[0]
	var marker:Node3D = g.breakables._prop(g.marge.position.z-16.,1,0.)
	var at := marker.global_transform
	g.breakables.props.erase(marker)
	marker.queue_free()
	b.pos = at.origin
	b.node.global_transform = at
	b.yaw = at.basis.get_euler().y
	b.speed = 24.
	g.breakables._barrier(at*Vector3(0,0,-3.6),b.yaw)
	g.pickers._wreck(b)
	for ui in g.find_children("*","CanvasLayer",true,false): ui.hide()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 55
	cam.make_current()
	for i in 53:
		await physics_frame
		if i not in [11,19,27,39,50]: continue
		var focus:Vector3 = b.wreck_body.global_position
		cam.position = focus+at.basis*Vector3(-5.3,.46,-4.85)
		cam.look_at(focus-Vector3.UP*.32)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://out/Wreck%d.png"%i)
	print("Secondary strikes ",g.impacts.chains)
	quit()
