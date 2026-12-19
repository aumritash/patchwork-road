extends Node3D
## Short, bounded trails behind the last axle. Never draw a line across a respawn.
const Ground := preload("res://game/demo/ground.gd")
const Route := preload("res://game/world/route.gd")
const Seam := preload("res://game/world/seam.gd")
const Kit := preload("res://game/world/mesh_kit.gd")
const CAP := 216
var truck
var tracks := MultiMesh.new()
var written := 0
var rim := MeshInstance3D.new()
var frost := 0.
var prev := PackedVector3Array()
var flocks: Array[Dictionary] = []


func setup(m) -> void:
	truck = m
	var st := Kit.begin()
	for x: float in [-.107,.107]:
		Kit.box(st,Transform3D(Basis(),Vector3(x,0,0)),Vector3(.185,.013,1.),Color.WHITE)
		for j in 4:
			Kit.box(st,Transform3D(Basis(Vector3.UP,signf(x)*.36),Vector3(x*1.76,.003,j*.25-.375)),Vector3(.102,.016,.132),Color.WHITE)
	tracks.transform_format = MultiMesh.TRANSFORM_3D
	tracks.use_colors = true
	tracks.mesh = Kit.finish(st)
	tracks.instance_count = CAP
	tracks.visible_instance_count = 0
	var trail := MultiMeshInstance3D.new()
	trail.multimesh = tracks
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)
	_roosts()
	var ice := Kit.begin()
	for s: float in [-1.,1.]:
		for j in 47:
			var p := Vector3(s*1.32,0,-2.35+j*.19)
			Kit.limb(ice,p,p+Vector3.BACK*.21,.052,.043,6,Color("d4e6ed"))
			if j%3!=0:
				Kit.limb(ice,p,p+Vector3.DOWN*(.145+.104*sin(j*1.41+s)),.033,.004,5,Color("a6cbd9"))
	rim.mesh = Kit.finish(ice)
	rim.position.y = 4.074
	rim.hide()
	truck.body.add_child(rim)


func _physics_process(dt: float) -> void:
	if not truck: return
	frost = move_toward(frost,truck.snow_cover,dt*.055)
	rim.visible = frost>.025
	if rim.visible: rim.scale.y = frost
	var rear: Vector3 = truck.position-truck.forward()*5.61
	for i in 2:
		var point: Vector3 = rear+truck.right()*(1.144 if i else -1.144)
		if prev.size()<=i:
			prev.append(point)
			continue
		var d := point.distance_to(prev[i])
		if d<.67: continue
		var a := prev[i]
		prev[i] = point
		if d>2.8: continue
		var snow := point.z<Seam.boundary()-4.
		if not snow and Ground.on_road(point.x,point.z): continue
		a.y = Ground.height(a.x,a.z)+.021
		point.y = Ground.height(point.x,point.z)+.021
		var frame := Basis.looking_at(point-a).scaled_local(Vector3(1.,1.,point.distance_to(a)+.035))
		var slot := written%CAP
		tracks.set_instance_transform(slot,Transform3D(frame,(point+a)*.5))
		tracks.set_instance_color(slot,Color("674438") if truck.slush>.26 else Color("53627f") if snow else Color("a66942"))
		written += 1
		tracks.visible_instance_count = mini(CAP,written)
	for flock in flocks:
		if flock.t>=5.: continue
		var gap: float = truck.position.z-flock.z
		if gap>155. or gap< -90.:
			flock.root.hide()
			continue
		flock.root.show()
		if flock.t==0. and (gap>31. or gap< -8.): continue
		flock.t += dt
		if flock.t>=5.:
			flock.root.hide()
			continue
		for i in flock.birds.size():
			var bird: Node3D = flock.birds[i]
			var t := maxf(0.,float(flock.t)-i*.063)
			var side := -1. if i%3==0 else 1.
			bird.position = flock.perch[i]+Vector3(side*(3.+i*.39)*t,(3.6+i*.44)*t+.25*sin(t*6.),-t*(5.+i*.6))
			bird.rotation.x = .42*exp(-t)
			for j in 2:
				bird.get_child(j).rotation.y = (0. if j else PI)-(.0 if t>.19 else 1.31*(1.-t/.19))*(1. if j else -1.)
				bird.get_child(j).rotation.z = (1. if j else -1.)*sin(t*15.)*.94


func _roosts() -> void:
	var dark := Color("251f28")
	var body := Kit.begin()
	Kit.limb(body,Vector3(0,.04,.23),Vector3(0,.077,-.12),.045,.095,7,dark)
	Kit.limb(body,Vector3(0,.07,-.12),Vector3(0,.175,-.18),.088,.066,7,dark)
	Kit.limb(body,Vector3(0,.15,-.18),Vector3(0,.149,-.32),.048,.002,5,Color("a46332"))
	var bird_mesh := Kit.finish(body)
	var wing := Kit.begin()
	Kit.limb(wing,Vector3.ZERO,Vector3(.29,.088,-.064),.083,.072,5,dark)
	for j in 4:
		Kit.limb(wing,Vector3(.25,.075,-.104+j*.044),Vector3(.62-j*.038,.019,.018+j*.068),.043,.004,5,dark)
	var wing_mesh := Kit.finish(wing)
	for z: float in [564.,161.,-674.]:
		var group := Node3D.new()
		add_child(group)
		group.hide()
		var flock := {"root":group,"z":z,"birds":[],"perch":[],"t":0.}
		for i in 6:
			var at := Route.point(z+i*1.38)+Route.right(z)*(1.2+sin(i*4.)*2.9)
			at.y = Ground.height(at.x,at.z)+.083
			var bird := MeshInstance3D.new()
			bird.mesh = bird_mesh
			bird.position = at
			group.add_child(bird)
			for s: float in [-1.,1.]:
				var vane := MeshInstance3D.new()
				vane.mesh = wing_mesh
				vane.position.y = .081
				vane.rotation.y = (PI if s<0 else 0.)-1.31*s
				vane.rotation.z = -.15*s
				bird.add_child(vane)
			flock.birds.append(bird)
			flock.perch.append(at)
		flocks.append(flock)
