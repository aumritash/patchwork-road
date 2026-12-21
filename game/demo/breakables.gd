extends Node3D
## Each plank has its own local hit box. The same mesh becomes debris.
const SCALE_FACTOR := preload("res://game/demo/marge.gd").RIG_SCALE
const Kit := preload("res://game/world/mesh_kit.gd")
const Ground := preload("res://game/demo/ground.gd")
const Route := preload("res://game/world/route.gd")
const Seam := preload("res://game/world/seam.gd")
const WOOD := Color("955432")
const PAINT := Color("f6d591")
var props: Array[Node3D] = []
var shells := {}
var fractured := 0
var game
var broken := 0
var rng := RandomNumberGenerator.new()

func _piece(root: Node3D, origin: Vector3, size: Vector3, c: Color, tilt := 0.0) -> void:
	var part := MeshInstance3D.new()
	var st := Kit.begin()
	# Keep the board and its inset fasteners together as one collision and debris mesh.
	Kit.box(st,Transform3D.IDENTITY,size,c)
	var axis := size.max_axis_index()
	var dir := Vector3.ZERO
	dir[axis] = 1
	var up := Vector3.UP if axis == 0 else Vector3.RIGHT
	var depth := size.z*.5
	if axis != 2:
		for i in 4:
			var p := up*size.dot(up)*(.19*sin(i*7.55+size.y))
			p.z = depth+.001
			Kit.limb(st,p-dir*size[axis]*.41,p+dir*size[axis]*(.09+.08*i),.003,.0003,3,c.darkened(.21))
		for side: int in [-1,1]:
			var p := dir*(side*size[axis]*.365)+Vector3.BACK*depth
			Kit.limb(st,p,p+Vector3.BACK*.007,.014,.011,6,Color("453c33"))
	part.mesh = Kit.finish(st)
	part.set_meta("dye",c)
	part.set_meta("size",size)
	root.add_child(part)
	part.position = origin
	part.rotation.z = tilt

func _prop(z: float, side: int, offset: float) -> Node3D:
	var prop := Node3D.new()
	var p := Route.point(z)+Route.right(z)*side*offset
	p.y = Ground.height(p.x,p.z)
	add_child(prop)
	prop.position = p
	prop.rotation.y = Basis.looking_at(Route.forward(z)).get_euler().y
	props.append(prop)
	return prop

func setup(scene: Node) -> void:
	game = scene
	game.pickers.roadblock.connect(_barrier)
	rng.seed = 701
	for side: int in [-1,1]:
		for k in 9:
			var marker := _prop(Seam.boundary()+64-k*16,side,Route.ROAD_HALF_WIDTH+.36+.32*sin(k*5.6))
			var h := 1.36+.24*cos(k*2.5)
			var c := Color("bf3140") if Seam.d(marker.position.x,marker.position.z)<0 else Color("40578c")
			_piece(marker,Vector3.UP*h*.25,Vector3(.14,h*.5,.14),WOOD)
			_piece(marker,Vector3.UP*h*.75,Vector3(.14,h*.5,.14),WOOD)
			_piece(marker,Vector3.UP*h,Vector3(.165,.28,.165),PAINT)
			_piece(marker,Vector3(.23,h-.05,0),Vector3(.47,.14,.06),c,-.2)
			_piece(marker,Vector3(.47,h-.24,0),Vector3(.12,.38,.05),c,.22)
	for z in [644,566,402,335,230,152,75,12,-60,-251,-322,-458,-534,-594,-728,-922,-1010,-1190,-1320]:
		var side := 1 if z%3==0 else -1
		var rail := _prop(z,side,Route.ROAD_HALF_WIDTH-.24)
		var stripe := Color("c84223") if z>Seam.boundary() else Color("214d75")
		for x in [-.72,.72]:
			_piece(rail,Vector3(x,.58,0),Vector3(.14,1.16,.14),WOOD)
			_piece(rail,Vector3(x,.07,0),Vector3(.18,.14,.76),WOOD)
		for i in 6:
			_piece(rail,Vector3((i-2.5)*.34,.92,.09),Vector3(.34,.36,.096),stripe if i%2 else PAINT)
		var crate := _prop(z-5,side,Route.ROAD_HALF_WIDTH-.67)
		for i in 4:
			_piece(crate,Vector3(0,.135+i*.267,0),Vector3(1.1,.259,1),WOOD.lightened(.045*i))
		for x in [-.49,.49]:
			_piece(crate,Vector3(x,.54,.525),Vector3(.11,1.08,.08),PAINT)
		_piece(crate,Vector3(0,.54,.57),Vector3(1.27,.105,.06),PAINT,.76)

func _barrier(at: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(at.x,Ground.height(at.x,at.z),at.z)
	root.rotation.y = yaw
	root.set_meta("blockade",true)
	props.append(root)
	for side in [-1.,1.]:
		_piece(root,Vector3(.86*side,.57,0),Vector3(.125,1.14,.22),WOOD)
		_piece(root,Vector3(.86*side,.09,0),Vector3(.2,.18,.82),WOOD)
	for i in 8:
		_piece(root,Vector3((i-3.5)*.31,.78,.14),Vector3(.31,.46,.11),PAINT if i%2 else Color("d33b23"))

func _physics_process(dt: float) -> void:
	var truck: Node3D = game.marge
	for i in range(props.size()-1,-1,-1):
		var prop := props[i]
		if absf(prop.position.z-truck.position.z)>36.: continue
		if not shells.has(prop): _shell(prop)
		var smashed := false
		for b in game.pickers.buggies:
			if b.state not in ["ram","chase"] or b.speed<4.: continue
			if absf(b.pos.z-prop.position.z)>3.5: continue
			var hit: Vector3 = b.node.to_local(prop.position)
			if absf(hit.x)>1.65 or absf(hit.z)>2.45: continue
			fracture(prop,b.pos+Vector3.UP*.72,-b.node.global_basis.z*b.speed*.52,450.*b.speed*b.speed)
			b.speed *= .86
			b.roll = .22
			smashed = true
			break
		if smashed or absf(prop.position.z-truck.position.z)>8*SCALE_FACTOR: continue
		var local := truck.to_local(prop.position)
		var radius := .1 if prop.get_child_count()==5 else .55 if prop.get_child_count()==7 else 1.0
		if absf(local.x)<1.34*SCALE_FACTOR+radius and absf(local.z-SCALE_FACTOR)<5.86*SCALE_FACTOR+minf(.5,radius) and absf(truck.speed)>.08:
			fracture(prop,truck.position+truck.forward()*clampf(-local.z,-7.,5.6)+Vector3.UP*.62,truck.forward()*truck.speed*.68,1900.*truck.speed*truck.speed)
			truck.speed *= .73 if prop.has_meta("blockade") else .96
			game.player.shake(.26)

func _shell(prop:Node3D) -> void:
	var shell := StaticBody3D.new()
	shell.collision_layer = game.impacts.SCENERY
	shell.collision_mask = game.impacts.LOOSE
	shell.set_meta("assembly",prop)
	add_child(shell)
	shell.global_transform = prop.global_transform
	shells[prop] = shell
	for child in prop.get_children():
		var shape := BoxShape3D.new()
		shape.size = child.get_meta("size")
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.transform = child.transform
		shell.add_child(cs)

func shoot(a:Vector3,b:Vector3) -> bool:
	var hit:Node3D
	var point := b
	var best := INF
	for prop in props:
		if absf(prop.position.z-b.z)>absf(b.z-a.z)+2: continue
		for part:MeshInstance3D in prop.get_children():
			var local = part.get_aabb().grow(.045).intersects_segment(part.to_local(a),part.to_local(b))
			if local==null: continue
			var p := part.to_global(local)
			var dist := a.distance_squared_to(p)
			if dist<best:
				best = dist
				hit = prop
				point = p
	if game.impacts.buildings.shoot(a,point): return true
	if hit==null: return false
	fracture(hit,point,(b-a).normalized()*7.5,460.)
	return true

func shatter(prop:Node3D,impulse:Vector3) -> void:
	fracture(prop,prop.global_position+Vector3.UP*.6,impulse,100000.)

func fracture(prop:Node3D,point:Vector3,velocity:Vector3,energy:float) -> void:
	if prop not in props: return
	var parts := prop.get_children()
	if parts.is_empty(): return
	var bounds := []
	var nearest := 0
	var best := INF
	for index in parts.size():
		var p:MeshInstance3D = parts[index]
		var box := p.get_aabb()
		bounds.append(p.transform*box)
		var local := p.to_local(point)
		var dist := local.distance_squared_to(local.clamp(box.position,box.end))
		if dist<best:
			best = dist
			nearest = index
	# Start at the actual contact. Propagate damage through nearby joints.
	# A remaining board stays in place only if it still has a path to a footing.
	var live := []
	var frontier := []
	var radius := clampf(sqrt(energy)*.004,0.,3.4)
	var origin:Vector3 = bounds[nearest].get_center()
	for i in parts.size():
		var box:AABB = bounds[i]
		var intact := i!=nearest and box.get_center().distance_to(origin)>radius
		live.append(intact)
		if intact and box.position.y<.08: frontier.append(i)
	var held := {}
	while not frontier.is_empty():
		var k:int = frontier.pop_back()
		if held.has(k): continue
		held[k] = true
		for j in parts.size():
			if live[j] and not held.has(j) and bounds[k].grow(.067).intersects(bounds[j]): frontier.append(j)
	if shells.has(prop):
		shells[prop].collision_layer = 0
		shells[prop].collision_mask = 0
		shells[prop].queue_free()
		shells.erase(prop)
	game.sound.world_cue("impact_wood_heavy_001",prop.position+Vector3.UP*.68,-8.,rng.randf_range(.74,1.07),16.)
	for i in parts.size():
		if held.has(i): continue
		var part:MeshInstance3D = parts[i]
		var away := (part.global_position-point).normalized()
		var falloff := 1./(1.+best+origin.distance_squared_to(bounds[i].get_center()))
		var v := (velocity*.85+away*1.54+Vector3.UP*1.27)*falloff if not live[i] else Vector3.ZERO
		var size:Vector3 = part.get_meta("size")
		var axis := size.max_axis_index()
		if i==nearest and size[axis]>.37 and energy>210.:
			_split(part,axis,size,point,v)
		else:
			game.impacts.board(part,v,point)
		fractured += 1
	if prop.get_child_count()==0:
		props.erase(prop)
		broken += 1
		prop.queue_free()
	else: _shell(prop)

func _split(part:MeshInstance3D,axis:int,size:Vector3,point:Vector3,v:Vector3) -> void:
	var centre := part.to_local(point)
	var cut := clampf(centre[axis],-.29*size[axis],.29*size[axis])
	var dye:Color = part.get_meta("dye")
	var base := part.global_transform
	var lateral := (axis+1)%3
	var normal := (axis+2)%3
	# Two complementary jagged caps through the section. Preserve each half's
	# original painted surface and expose the lighter end grain at the cut.
	for side in [-1.,1.]:
		var st := Kit.begin()
		var line := Vector3.ZERO
		line[axis] = side
		var u := Vector3.ZERO
		u[lateral] = size[lateral]*.5
		var w := Vector3.ZERO
		w[normal] = size[normal]*.5
		var last_a := Vector3.ZERO
		var last_b := Vector3.ZERO
		for j in 8:
			var f := float(j)/7.
			var a := u*(2.*f-1.)+line*size[axis]*.5
			var b := u*(2.*f-1.)
			b[axis] = cut+sin(j*4.1)*minf(.084,size[axis]*.1)
			if j>0:
				Kit.quad(st,last_a+w,a+w,b+w,last_b+w,dye,w)
				Kit.quad(st,last_a-w,a-w,b-w,last_b-w,dye,-w)
				Kit.quad(st,last_a+w,a+w,a-w,last_a-w,dye,line)
				Kit.quad(st,last_b+w,b+w,b-w,last_b-w,WOOD.lightened(.34),-line)
			if j==0 or j==7: Kit.quad(st,a+w,a-w,b-w,b+w,dye,u if j else -u)
			last_a = a
			last_b = b
		var half := MeshInstance3D.new()
		half.mesh = Kit.finish(st)
		add_child(half)
		half.global_transform = base
		game.impacts.board(half,v+base.basis*line*1.21,point,"Splinter")
	part.get_parent().remove_child(part)
	part.queue_free()
