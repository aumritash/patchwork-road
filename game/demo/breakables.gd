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
var fragments: Array[Dictionary] = []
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

func shoot(a: Vector3,b: Vector3) -> bool:
	for prop in props:
		if absf(prop.position.z-b.z)>absf(b.z-a.z)+2: continue
		for part: MeshInstance3D in prop.get_children():
			if part.get_aabb().grow(.045).intersects_segment(part.to_local(a),part.to_local(b)) != null:
				shatter(prop,(b-a).normalized()*6)
				return true
	return false

func shatter(prop: Node3D, impulse: Vector3) -> void:
	props.erase(prop)
	broken += 1
	game.sound._layer("impact_wood_heavy_001",-6,rng.randf_range(.74,1.07))
	for plank in prop.get_children():
		plank.reparent(self)
		var v := impulse*rng.randf_range(.35,.86)+Vector3(rng.randf_range(-3,3),rng.randf_range(1,5),rng.randf_range(-2,2))
		fragments.append({"part":plank,"vel":v,"spin":Vector3(rng.randf_range(-6,6),2,rng.randf_range(-5,5)),"age":0.0})
	prop.queue_free()

func _physics_process(dt: float) -> void:
	var truck: Node3D = game.marge
	for i in range(props.size()-1,-1,-1):
		var prop := props[i]
		if absf(prop.position.z-truck.position.z)>8*SCALE_FACTOR: continue
		var local := truck.to_local(prop.position)
		var radius := .1 if prop.get_child_count()==5 else .55 if prop.get_child_count()==7 else 1.0
		if absf(local.x)<1.34*SCALE_FACTOR+radius and absf(local.z-SCALE_FACTOR)<5.86*SCALE_FACTOR+minf(.5,radius) and absf(truck.speed)>.08:
			shatter(prop,truck.forward()*truck.speed*.68)
			truck.speed *= .96
			game.player.shake(.26)
	for i in range(fragments.size()-1,-1,-1):
		var f := fragments[i]
		var part: MeshInstance3D = f.part
		f.age += dt
		if f.age>4:
			part.queue_free()
			fragments.remove_at(i)
			continue
		f.vel.y -= 13*dt
		part.position += f.vel*dt
		part.rotation += f.spin*dt
		var bottom := (part.transform*part.get_aabb()).position.y
		var floor_y := Ground.height(part.position.x,part.position.z)
		if bottom<floor_y:
			part.position.y += floor_y-bottom
			f.vel *= Vector3(.76,-.24,.76)
			f.spin *= .65
		if f.age>3: part.scale = Vector3.ONE*maxf(.001,4-f.age)
