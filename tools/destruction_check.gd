extends SceneTree
var errors := 0
func _initialize():
	call_deferred("_go")

func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors += 1

func _go():
	var g = load("res://game/demo/demo.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.marge.driver = "none"
	g.marge.speed = 0.
	var wood = g.breakables
	var sim = g.impacts
	var z:float = g.marge.position.z-19.
	var post:Node3D = wood._prop(z,1,0.)
	for p in [Vector3(0,.56,0),Vector3(0,1.68,0),Vector3(1.5,.56,0)]:
		wood._piece(post,p,Vector3(.14,1.12,.14),wood.WOOD)
	var top:MeshInstance3D = post.get_child(1)
	check(wood.shoot(post.to_global(Vector3(0,.55,2)),post.to_global(Vector3(0,.55,-2))),"Local hit")
	check(post.get_child_count()==1 and sim.pieces.size()==3,"Only unsupported boards fall, cut produces two pieces")
	var loose:RigidBody3D = top.get_parent()
	check(loose.continuous_cd and loose.mass>1.,"Dynamic board with CCD")
	var target:Node3D = wood._prop(z-9.,1,0.)
	wood._piece(target,Vector3(0,.7,0),Vector3(.45,1.4,.16),wood.WOOD)
	wood._shell(target)
	var slug := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE*.38
	slug.mesh = mesh
	g.add_child(slug)
	slug.global_transform = target.global_transform.translated_local(Vector3(0,.72,2.2))
	sim.board(slug,-target.global_basis.z*16.,slug.global_position)
	for frame in 125: await physics_frame
	check(sim.chains>0 and not is_instance_valid(target),"Debris causes a second fracture")
	check(sim.impacts>0 and top.global_position.y<post.global_position.y+1. and top.global_position.y>post.global_position.y-.4,"Loose part lands on terrain")
	g.marge.safe = false
	g.roadside.break_part("mirror0",true)
	check(not g.roadside.trim.mirror0.visible,"Missing trim restored from checkpoint")
	var count:int = sim.released
	g.roadside.break_part("lamp0")
	g.roadside.break_part("lamp0")
	check(sim.released==count+1 and not g.roadside.trim.lamp0.visible,"Lamp rim breaks off once")
	for body in sim.pieces: check(body.position.is_finite() and body.linear_velocity.length()<25.,"Bounded motion")
	print("Destruction checks finished with ",errors," failures")
	quit(errors)
