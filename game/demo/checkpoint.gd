extends Node3D
## An abandoned inspection post just before the chase.
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const Solids := preload("res://game/world/solids.gd")
const Kit := preload("res://game/world/mesh_kit.gd")
const STATION := 323.0
var patrol := preload("res://assets/models/patrol.glb").instantiate() as Node3D
var door := preload("res://assets/models/patrol_door.glb").instantiate() as Node3D
var booth := preload("res://assets/models/gatehouse.glb").instantiate() as Node3D
var beacon := MeshInstance3D.new()
var birds: Array[Node3D] = []
var flight := -1.0
var clock := 0.0


func _site(z: float, offset: float) -> Vector3:
	var p := Route.point(z)+Route.right(z)*offset
	p.y = Ground.height(p.x,p.z)
	return p


func _ready() -> void:
	booth.position = _site(STATION,-10.1)
	add_child(booth)
	Solids.add(booth.position.x,booth.position.z,1.58)
	Solids.add(booth.position.x+1.72,booth.position.z+1.21,.39)
	Solids.add(booth.position.x+2.92,booth.position.z+1.63,.72)
	for i in 2:
		var signboard := Label3D.new()
		signboard.text = "INSPECTION" if i==0 else "LANE  09    /    STOP"
		signboard.font_size = 80
		signboard.pixel_size = .0069 if i==0 else .0036
		signboard.position = Vector3(0,4.16,1.49) if i==0 else Vector3(0,3.68,1.49)
		signboard.render_priority = 12
		signboard.outline_size = 0
		signboard.modulate = Color("f6dca8")
		signboard.double_sided = false
		booth.add_child(signboard)
	patrol.position = _site(STATION-9.,-8.7)
	patrol.rotation.y = .32
	add_child(patrol)
	for z in [-1.57,0.,1.52]:
		var p := patrol.transform*Vector3(0,0,z)
		Solids.add(p.x,p.z,1.17)
	# A clipboard clipped to the flatbed. Its face is the interaction target.
	var board := Kit.begin()
	Kit.box(board,Transform3D(Basis(),Vector3(1.07,1.38,-1.35)),Vector3(.055,.62,.46),Color("683521"))
	Kit.box(board,Transform3D(Basis(),Vector3(1.102,1.38,-1.35)),Vector3(.015,.55,.41),Color("f3d196"))
	Kit.box(board,Transform3D(Basis(),Vector3(1.122,1.65,-1.35)),Vector3(.035,.08,.19),Color("545053"))
	for i in 9:
		var width := .19+.13*absf(sin(i*.82))
		var pt := Vector3(1.113,1.46-.037*i,-1.19-width*.5)
		Kit.box(board,Transform3D(Basis(),pt),Vector3(.006,.009,width),Color("6a5745"))
	var paper := MeshInstance3D.new()
	paper.mesh = Kit.finish(board)
	patrol.add_child(paper)
	var header := Label3D.new()
	header.text = "NIGHT SHIFT"
	header.font_size = 60
	header.pixel_size = .0008
	header.position = Vector3(1.122,1.54,-1.35)
	header.rotation.y = PI*.5
	header.render_priority = 12
	header.modulate = Color("6a241c")
	header.outline_size = 0
	header.double_sided = false
	patrol.add_child(header)
	patrol.add_child(door)
	door.position = Vector3(.92,0,.93)
	door.rotation.y = -.85
	var glass := Kit.begin()
	Kit.limb(glass,Vector3(0,2.41,.07),Vector3(0,2.63,.07),.157,.132,12,Color("ffae35"))
	beacon.mesh = Kit.finish(glass,Kit.glow())
	patrol.add_child(beacon)
	# Concrete blocks flank an open lane. A snapped section lies beside the booth.
	var st := Kit.begin()
	for side in [-1,1]:
		for j in 3:
			var p := _site(STATION+2+j*2.6,side*(Route.ROAD_HALF_WIDTH+1.23))
			var angle := .16*sin(j*4.+side)
			var basis := Basis(Vector3.UP,angle)
			Kit.box(st,Transform3D(basis,p+Vector3.UP*.2),Vector3(.85,.47,2.35),Color("706356"))
			Kit.box(st,Transform3D(basis,p+Vector3.UP*.67),Vector3(.46,.73,2.35),Color("998977"))
			for k in 5:
				var c := Color("ce8a33") if k%2 else Color("29262a")
				Kit.box(st,Transform3D(basis,p+basis*Vector3(0,.87,(k-2)*.46)),Vector3(.47,.224,.45),c)
			for z in [-.65,.65]:
				var hit := p+basis*Vector3(0,0,z)
				Solids.add(hit.x,hit.z,.58)
	for i in 7:
		var pos := _site(STATION-2.-i*.32,-Route.ROAD_HALF_WIDTH-1.6+i*.14)
		Kit.box(st,Transform3D(Basis(Vector3.UP,-.41),pos+Vector3.UP*.097),Vector3(.19,.18,.34),Color("a63d24") if i%2 else Color("cabb8e"))
	var barriers := MeshInstance3D.new()
	barriers.mesh = Kit.finish(st)
	add_child(barriers)
	for i in 5:
		var bird := Node3D.new()
		booth.add_child(bird)
		bird.position = Vector3(-1.65+i*.78,4.61,1.36)
		birds.append(bird)
		for side in [-1,1]:
			var wing := MeshInstance3D.new()
			var feathers := Kit.begin()
			Kit.limb(feathers,Vector3.ZERO,Vector3(side*.21,.04,0),.083,.06,5,Color("241f20"))
			Kit.limb(feathers,Vector3(side*.21,.04,0),Vector3(side*.46,0,.13),.061,.004,5,Color("211c1d"))
			wing.mesh = Kit.finish(feathers)
			bird.add_child(wing)


func _process(dt: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var distance := camera.global_position.distance_to(booth.global_position)
	if distance > 145.: return
	clock += dt
	door.rotation.y = -.89+.3*sin(clock*1.72)+.09*sin(clock*3.1)
	beacon.visible = fmod(clock,1.52)<.29
	if distance < 34. and flight < 0.: flight = 0.
	if flight >= 0.: flight += dt
	for i in birds.size():
		var bird := birds[i]
		var t := maxf(0.,flight-i*.14)
		bird.visible = t < 8.
		if not bird.visible: continue
		bird.position = Vector3(-1.65+i*.78+t*(3.2+i),4.61+t*(3.+.6*i)+.21*sin(t*6.),1.36-t*(4.+i))
		for wing: Node3D in bird.get_children():
			wing.rotation.z = (wing.get_index()*2-1)*(.93*sin(t*19.+i) if t>0. else 1.19)
