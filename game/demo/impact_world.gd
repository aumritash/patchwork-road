extends Node3D
## Dynamic wreckage has a separate collision layer. It sees the road, world
## solids, moving vehicle hulls and other fragments without trapping walkers.
const Ground := preload("res://game/demo/ground.gd")
const LOOSE := 8
const SCENERY := 16
const TILE := 24
const LIMIT := 104
const MAX_WRECKS := 8
var game
var pieces:Array[RigidBody3D] = []
var wrecks:Array[RigidBody3D] = []
var tiles := {}
var tick := 0
var last_bang := -90
var impacts := 0
var released := 0
var chains := 0
const Metal := preload("res://game/demo/metalwork.gd")
var buildings := preload("res://game/demo/structures.gd").new()
# CPU mesh work runs on immutable snapshots. Only the main thread can
# commit a mesh, touch a node or supersede an older change on that panel.
var work := {}
func submit(target:MeshInstance3D,solve:Callable,commit:Callable) -> void:
	work[target.get_instance_id()] = [WorkerThreadPool.add_task(solve),target,commit]

func flush(id:int,discard:=false) -> void:
	if not work.has(id): return
	var item:Array = work[id]
	WorkerThreadPool.wait_for_task_completion(item[0])
	work.erase(id)
	if not discard and is_instance_valid(item[1]): item[2].call()

func _process(_dt:float) -> void:
	for id in work.keys():
		if WorkerThreadPool.is_task_completed(work[id][0]): flush(id)

func _exit_tree() -> void:
	for id in work.keys(): flush(id,true)

var truck_skin := Metal.new()
var soil := preload("res://game/demo/excavation.gd").new()
var rubber := PhysicsMaterial.new()
var wood := PhysicsMaterial.new()
var metal := PhysicsMaterial.new()

func setup(scene) -> void:
	game = scene
	name = "ImpactWorld"
	rubber.bounce = .43
	rubber.friction = .89
	wood.bounce = .16
	wood.friction = .59
	metal.bounce = .11
	metal.friction = .48
	# AnimatableBody3D treats a checkpoint teleport as one frame of motion.
	# A separate collision hull uses the driver's actual velocity instead.
	var hull := StaticBody3D.new()
	hull.name = "ImpactHull"
	hull.collision_layer = SCENERY
	hull.collision_mask = LOOSE
	game.marge.add_child(hull)
	truck_skin.bind_hull(hull,Vector3(2.95,4.26,12.68),Vector3(0,2.475,1.18),10)
	var world := game.get_node_or_null("WorldColliders") as StaticBody3D
	if world: world.collision_layer |= SCENERY
	game.pickers.physics = self
	soil.setup(game)
	buildings.setup(game)
	truck_skin.setup(game.marge.body,true,self)
	game.marge.collision_at.connect(func(p:Vector3): dent_truck(p,absf(game.marge.speed)+6.))
	game.marge.hull_changed.connect(func(hp:float):
		if hp>=100. and not truck_skin.history.is_empty(): truck_skin.repair())

func dent_truck(p:Vector3,force:float) -> void:
	if not game.marge.safe: truck_skin.strike(p,force)

func dent_car(car:Node3D,p:Vector3,force:float) -> void:
	if is_instance_valid(car) and car.has_meta("metal"):
		car.get_meta("metal").strike(p,force)

func _collider(parent:CollisionObject3D,shape:Shape3D,at:Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at
	parent.add_child(cs)
	return cs

func _box(parent:CollisionObject3D,size:Vector3,at:=Vector3.ZERO) -> void:
	var shape := BoxShape3D.new()
	shape.size = size.max(Vector3.ONE*.035)
	shape.margin = minf(.015,shape.size[shape.size.min_axis_index()]*.19)
	_collider(parent,shape,at)

func car_proxy(car:Node3D) -> void:
	var skin := Metal.new()
	skin.setup(car.get_node("Body"),false,self)
	car.set_meta("metal",skin)
	var proxy := StaticBody3D.new()
	proxy.name = "ImpactHull"
	proxy.collision_layer = SCENERY
	proxy.collision_mask = LOOSE
	car.add_child(proxy)
	skin.bind_hull(proxy,Vector3(1.97,1.21,3.8),Vector3.UP*.98,4)

# Static heightfields stay at their original world coordinates while wheels roll away.
func _ground(at:Vector3) -> void:
	var centre := Vector2i(floori(at.x/TILE),floori(at.z/TILE))
	var u := at.x-centre.x*TILE
	var v := at.z-centre.y*TILE
	for x in range(-1 if u<4. else 0,2 if u>TILE-4. else 1):
		for z in range(-1 if v<4. else 0,2 if v>TILE-4. else 1):
			var key := centre+Vector2i(x,z)
			if tiles.has(key):
				tiles[key].last = tick
				continue
			var body := StaticBody3D.new()
			body.collision_layer = SCENERY
			body.collision_mask = LOOSE
			var shape := HeightMapShape3D.new()
			shape.map_width = TILE+1
			shape.map_depth = TILE+1
			var heights := PackedFloat32Array()
			heights.resize((TILE+1)*(TILE+1))
			for j in TILE+1:
				for i in TILE+1:
					heights[j*(TILE+1)+i] = Ground.height(key.x*TILE+i,key.y*TILE+j)
			shape.map_data = heights
			_collider(body,shape,Vector3.ZERO)
			body.position = Vector3(key.x+.5,0,key.y+.5)*TILE
			add_child(body)
			tiles[key] = {"body":body,"last":tick}

func _dynamic(kind:String,kg:float,xf:Transform3D) -> RigidBody3D:
	_ground(xf.origin)
	var body := RigidBody3D.new()
	body.name = kind
	body.set_meta("kind",kind)
	body.set_meta("birth",tick)
	body.mass = kg
	body.collision_layer = LOOSE
	body.collision_mask = SCENERY|LOOSE
	body.continuous_cd = true
	body.can_sleep = true
	body.contact_monitor = true
	body.max_contacts_reported = 5
	body.physics_material_override = rubber if kind=="Wheel" else wood if kind in ["Board","Splinter"] else metal
	body.angular_damp = .09 if kind=="Wheel" else .36
	body.linear_damp = .07
	body.body_entered.connect(_strike.bind(body))
	body.transform = xf.orthonormalized()
	add_child(body)
	body.reset_physics_interpolation()
	var group := wrecks if kind=="Wreck" else pieces
	group.append(body)
	if group.size() > (MAX_WRECKS if kind=="Wreck" else LIMIT):
		var victim:RigidBody3D = group[0]
		for other in group:
			if other.sleeping:
				victim = other
				break
		if kind=="Wreck": retire.call_deferred(victim)
		else: retire(victim)
	released += 1
	return body

func retire(body:RigidBody3D) -> void:
	if not is_instance_valid(body): return
	pieces.erase(body)
	wrecks.erase(body)
	if body.has_meta("picker"):
		var picker:Dictionary = body.get_meta("picker")
		picker.erase("wreck_body")
		game.pickers.buggies.erase(picker)
		body.remove_meta("picker")
	body.queue_free()

func _strike(other:Node,body:RigidBody3D) -> void:
	if not is_instance_valid(body) or body.is_queued_for_deletion(): return
	impacts += 1
	var incoming:Vector3 = body.get_meta("incoming",body.linear_velocity)
	var speed := incoming.length()
	if other is RigidBody3D: speed = (incoming-other.linear_velocity).length()
	var energy := .5*body.mass*speed*speed
	if body.has_meta("picker") and speed>4. and tick-int(body.get_meta("last_crush",-30))>9:
		var state := PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state and state.get_contact_count()>0:
			var at := state.get_contact_local_position(0)
			body.set_meta("last_crush",tick)
			dent_car.call_deferred(body.get_meta("picker").node,at,minf(speed,21.))
			if other.get_parent()==game.marge: dent_truck.call_deferred(at,speed)
	if other.has_meta("bay") and speed>4. and energy>820.:
		buildings.break_bay.call_deferred(other.get_meta("bay"),body.global_position,incoming,energy)
	if other.has_meta("assembly") and energy>58.:
		var assembly:Node3D = other.get_meta("assembly")
		if is_instance_valid(assembly):
			_chain.call_deferred(assembly,body.global_position,incoming,energy)
	if tick-last_bang<5 or speed<2.6 or energy<23.: return
	last_bang = tick
	var kind:String = body.get_meta("kind")
	var sound := "impact_metal_heavy_003" if kind in ["Wreck","Steel"] else "impact_wood_heavy_001" if kind in ["Board","Splinter"] else "impact_metal_light_002"
	game.sound.world_cue(sound,body.global_position,clampf(-32.+log(energy)*1.9,-28.,-10.),clampf(1.22-log(body.mass)*.095,.53,1.7),13.)
	if kind=="Wreck" and speed>5.:
		game.gun._sparks(body.position-Vector3.UP*.6,Vector3.UP)

func _chain(assembly:Node3D,point:Vector3,velocity:Vector3,energy:float) -> void:
	if not is_instance_valid(assembly) or assembly not in game.breakables.props: return
	chains += 1
	game.breakables.fracture(assembly,point,velocity.limit_length(16.),energy)

func board(part:MeshInstance3D,velocity:Vector3,point:Vector3,kind:="Board") -> RigidBody3D:
	var bounds := part.get_aabb()
	var size := bounds.size*part.global_basis.get_scale().abs()
	var xf := part.global_transform
	xf.origin = xf*bounds.get_center()
	var kg := clampf(size.x*size.y*size.z*(275. if kind=="Board" else 490.),.12,32.)
	var body := _dynamic(kind,kg,xf)
	_box(body,size)
	part.reparent(body,true)
	part.reset_physics_interpolation()
	# Force at the actual contact produces spin even for a stationary board.
	var arm := (point-xf.origin).limit_length(.45*size.length())
	body.linear_velocity = velocity
	body.angular_velocity = (arm.cross(velocity)*(6./maxf(size.length_squared(),.015))).limit_length(23.)
	return body

func bounds(root:Node3D) -> AABB:
	var all := AABB()
	var meshes := root.find_children("*","MeshInstance3D",true,false)
	if root is MeshInstance3D: meshes.append(root)
	for piece:MeshInstance3D in meshes:
		if not piece.mesh or not piece.visible: continue
		var xf := root.global_transform.orthonormalized().affine_inverse()*piece.global_transform
		var box:AABB = xf*piece.get_aabb()
		all = box if not all.has_volume() else all.merge(box)
	return all

func detach(part:Node3D,side:float,speed:float) -> RigidBody3D:
	var box := bounds(part)
	var wheel := part.has_meta("radius")
	var xf := part.global_transform.orthonormalized()
	var car := part.get_parent_node_3d()
	if car.name=="Body": car = car.get_parent_node_3d()
	var ahead := -car.global_basis.z.normalized()
	var out := car.global_basis.x.normalized()*side
	xf.origin = xf*box.get_center()
	var body := _dynamic("Wheel" if wheel else "Steel",26. if wheel else 18.,xf)
	if wheel:
		var tyre := CylinderShape3D.new()
		tyre.radius = clampf(float(part.get_meta("radius")),.27,.76)
		tyre.height = clampf(box.size.x,.16,.52)
		_collider(body,tyre,Vector3.ZERO).rotation.z = PI*.5
		body.angular_velocity = xf.basis.x*(-speed/tyre.radius)
	else:
		_box(body,box.size.max(Vector3.ONE*.08))
	part.reparent(body,true)
	part.reset_physics_interpolation()
	body.linear_velocity = ahead*speed+out*4.8+Vector3.UP*3.8
	body.angular_velocity += (Vector3.UP*.09+ahead*.055).cross(out*4.8+Vector3.UP*3.8)*6.
	return body

func wreck(b:Dictionary) -> void:
	var car:Node3D = b.node
	var proxy := car.get_node_or_null("ImpactHull") as StaticBody3D
	if proxy:
		proxy.collision_layer = 0
		proxy.collision_mask = 0
		proxy.queue_free()
	var xf := Transform3D(Basis(Vector3.UP,b.yaw),b.pos+Vector3.UP*1.02)
	var body := _dynamic("Wreck",910.,xf)
	var skin:Metal = car.get_meta("metal")
	_box(body,Vector3(1.69,1.13,2.17),Vector3(0,.54,.14))
	for wheel in b.wheels:
		var s := CylinderShape3D.new()
		s.height = .32
		s.radius = .48
		_collider(body,s,wheel.position-Vector3.UP*1.02).rotation.z = PI*.5
	body.set_meta("picker",b)
	b.wreck_body = body
	car.reparent(body,false)
	car.position = Vector3.DOWN*1.02
	car.rotation = Vector3.ZERO
	car.reset_physics_interpolation()
	skin.bind_hull(body,Vector3(2.23,.67,3.94),Vector3(0,-.32,0),4)
	var sign_roll := 1. if b.slot[0]>=0. else -1.
	body.linear_velocity = -xf.basis.z*b.speed
	body.angular_velocity = Vector3.UP*clampf(b.spin,-3.,3.)
	if b.get("overturn",false):
		if b.has("blast"):
			var offset:Vector3 = b.pos-b.blast
			if absf(offset.dot(xf.basis.x))>.12: sign_roll = -signf(offset.dot(xf.basis.x))
			body.linear_velocity += xf.basis.z*minf(17.,b.speed+3.)
		body.angular_velocity = Vector3.UP*.37
		body.linear_velocity += Vector3.UP*5.1
		body.angular_velocity += xf.basis.z*sign_roll*4.4
	else:
		body.linear_velocity += xf.basis.x*sign_roll*1.7
		body.angular_velocity += Vector3.UP*sign_roll*.94

func _physics_process(_dt:float) -> void:
	tick += 1
	game.marge.get_node("ImpactHull").constant_linear_velocity = game.marge.forward()*game.marge.speed
	for b in game.pickers.buggies:
		if b.state!="wreck" and is_instance_valid(b.node):
			b.node.get_node("ImpactHull").constant_linear_velocity = -b.node.global_basis.z*b.speed
	for group in [pieces,wrecks]:
		for i in range(group.size()-1,-1,-1):
			var body:RigidBody3D = group[i]
			if not is_instance_valid(body) or body.is_queued_for_deletion():
				group.remove_at(i)
				continue
			# Contact signals expose post-solver velocity. Keep the approach speed for energy.
			body.set_meta("incoming",body.linear_velocity)
			var age:int = tick-body.get_meta("birth")
			var far:bool = body.position.distance_squared_to(game.marge.position)>145.*145.
			if (far and age>100) or body.position.y< -90.:
				retire(body)
			elif tick%3==0: _ground(body.position)
	if tick%60==0:
		for k in tiles.keys():
			if tick-tiles[k].last>120:
				tiles[k].body.queue_free()
				tiles.erase(k)
