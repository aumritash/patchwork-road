extends SceneTree
const Ground := preload("res://game/demo/ground.gd")
var errors := 0
var cam:Camera3D
var photos := false
func _initialize():
	call_deferred("run")
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors += 1

func shot(eye:Vector3,focus:Vector3,id:String):
	if not photos: return
	cam.position = eye
	cam.look_at(focus)
	cam.make_current()
	for j in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://out/Forge"+id+".png")

func run():
	var g = load("res://game/demo/demo.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.marge.speed = 0.
	g.marge.driver = "none"
	g.marge.safe = false
	photos = "--photos" in OS.get_cmdline_user_args()
	if photos:
		for ui in g.find_children("*","CanvasLayer",true,false): ui.hide()
		cam = Camera3D.new()
		cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		root.add_child(cam)
		cam.fov = 51.
	var sim = g.impacts
	var body:MeshInstance3D = g.marge.body
	var original := body.mesh
	var wall:CollisionShape3D = g.marge.get_node("ImpactHull").get_child(0)
	var before_wall:Vector3 = wall.shape.size
	var point := body.to_global(Vector3(-1.27,1.58,-4.26))
	var eye := body.to_global(Vector3(-4.48,2.15,-7.42))
	await shot(eye,point,"Before")
	var start := Time.get_ticks_usec()
	sim.dent_truck(point,16.)
	print("Panel dispatch ms ",(Time.get_ticks_usec()-start)/1000.)
	for id in sim.work.keys(): sim.flush(id)
	check(body.mesh!=original and sim.truck_skin.changed>12,"Unique compressed mesh")
	check(wall.shape.size!=before_wall,"Dented collision section")
	var first := body.mesh
	for i in 14: await physics_frame
	sim.dent_truck(point,18.)
	for id in sim.work.keys(): sim.flush(id)
	check(body.mesh!=first and sim.truck_skin.history.size()==2,"Second impact compounds")
	for i in 15: await physics_frame
	await shot(eye,point,"Dent")
	sim.truck_skin.repair()
	check(body.mesh==original and wall.shape.size==before_wall,"Restore original panels")
	var p:Vector3 = g.marge.to_global(Vector3(0,0,-12))
	var h := Ground.height(p.x,p.z)
	sim._ground(p)
	start = Time.get_ticks_usec()
	sim.soil.dig(p,2.9,.75)
	print("Surface dispatch ms ",(Time.get_ticks_usec()-start)/1000.)
	check(Ground.height(p.x,p.z)<h-.69 and Ground.height(p.x+2.25,p.z)>h,"Bowl and lip")
	var road:MeshInstance3D = g.get_node("Road")
	for id in sim.work.keys(): sim.flush(id)
	check(road.get_aabb().position.y<-.64,"Asphalt geometry displaced")
	await shot(p+Vector3(4,2.7,4),p,"Crater")
	var stops = sim.buildings
	check(stops.stops.size()==7,"Four motel blocks, gatehouse, water tower and office")
	var site:Node3D
	for block in stops.stops:
		if block.get_meta("structure")=="motor_court" and (not site or block.position.distance_to(g.marge.position)<site.position.distance_to(g.marge.position)): site = block
	var at := site.to_global(Vector3(0,1.05,1.89))
	var from := site.to_global(Vector3(-4,3.8,14))
	await shot(from,at,"Stop")
	var before:int = stops.links.size()
	check(stops.shoot(site.to_global(Vector3(0,1.05,6)),site.to_global(Vector3(0,1.05,-4))),"Harpoon opens a section")
	stops.strike(at,-site.global_basis.z*21.,980000.)
	check(before-stops.links.size()>4 and sim.pieces.size()>4,"Column failure propagates")
	for i in 21: await physics_frame
	await shot(from,at,"Collapse")
	for i in 95: await physics_frame
	check(stops.lost.size()<=54,"Neighbouring buildings still standing")
	await shot(from,at,"After")
	print("Forge checks finished with ",errors," failures")
	quit(errors)
