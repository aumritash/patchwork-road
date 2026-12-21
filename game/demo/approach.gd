extends RefCounted
const K := preload("res://game/world/mesh_kit.gd")
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const Solids := preload("res://game/world/solids.gd")
const IRON := Color("473334")
const RUST := Color("a3402b")
const PALE := Color("f0cb92")
const SEA := Color("407573")


static func site(z: float, lateral: float) -> Vector3:
	var v := Route.point(z)+Route.right(z)*lateral
	v.y = Ground.height(v.x,v.z)
	return v


static func build() -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 409
	for section in 13:
		var base := 720.+section*300.
		var st := K.begin()
		for i in 10:
			var z := base+i*30.
			var side := -1. if (section/3)%2 else 1.
			# White enamel verge markers, with a missing one every few bends.
			if i!=4:
				var marker := site(z,side*7.45)
				K.limb(st,marker,marker+Vector3.UP*.96,.081,.065,6,PALE)
				K.limb(st,marker+Vector3.UP*.7,marker+Vector3.UP*.9,.086,.081,6,RUST)
			if absf(z-Route.LAST_STOP_Z)<73.: continue
			var a := site(z,-9.9)
			if i%2==0:
				var t := a+Vector3.UP*8.
				K.beam(st,a,t,.21,IRON)
				K.beam(st,t+Vector3.LEFT*1.7,t+Vector3.RIGHT*1.7,.22,IRON)
				Solids.add(a.x,a.z,.24)
				var next := site(z+60.,-9.9)+Vector3.UP*8.
				for x: float in [-1.4,1.4]:
					var prev := t+Vector3.RIGHT*x
					for j in range(1,6):
						var along := j*.2
						var v := t.lerp(next,along)+Vector3.RIGHT*x-Vector3.UP*sin(along*PI)
						K.beam(st,prev,v,.043,IRON)
						prev = v
			for j in 6:
				var rock := site(z+rng.randf_range(-14.,14.),rng.randf_range(9.,25.)*(1 if j%2 else -1))
				var r := rng.randf_range(.14,.77)
				K.cylinder(st,Transform3D(Basis(Vector3.UP,j),rock-Vector3.UP*.16),r*1.4,r*.75,r*.99,6,Color("a85e3e"),Color("d18c54"))
				if j==1:
					for k in 7:
						K.limb(st,rock,rock+Vector3.UP*(.6+.24*cos(k))+Vector3.RIGHT.rotated(Vector3.UP,k*.9)*.62,.089,.008,4,SEA)
			if i%3==0:
				var h := rng.randf_range(19.,64.)
				var mesa := site(z,side*rng.randf_range(63.,160.))-Vector3.UP*8.
				for band in 6:
					var radius := (.46-.045*band)*h
					K.cylinder(st,Transform3D(Basis(Vector3.UP,section*.71),mesa),radius,radius*.81,h*.167,7,[Color("913d39"),Color("c46e43"),Color("904436"),Color("c98954"),Color("bd6342"),Color("963e33")][band],PALE)
					mesa.y += h*.167
		if section in [9,10,11]: _catchers(st,base)
		elif section in [7,8]: _viaduct(st,base)
		elif section in [2,3,4]: _train(st,Route.FREIGHT_END_Z+(section-2)*300.)
		elif section<2: _wind(root,base)
		var strip := MeshInstance3D.new()
		strip.mesh = K.finish(st)
		strip.visibility_range_end = 1160.
		root.add_child(strip)
	for row in [[3870.,"SAL’S YARD","LAST STOP    1.4 km"],[3640.,"FOG FIELDS","COLLECTION SUSPENDED"],[3240.,"DRY RIVER","ROAD OPEN"],[2875.,"LAST STOP","FUEL    /    400 m"],[2580.,"GAS   →","SLOW    /    100 m"],[2140.,"FREIGHT YARD","DO NOT COUNT THE CARS"],[1160.,"WIND FARM","POWER OFFLINE"],[940.,"RELAY  6","KEEP RIGHT"]]:
		_sign(root,row)
	return root


static func _sign(root: Node3D,row: Array) -> void:
	var p := site(row[0],11.)
	var st := K.begin()
	for x: float in [-2.2,2.2]:
		K.beam(st,p+Vector3(x,-1.,0),p+Vector3(x,5.25,0),.18,IRON)
		Solids.add(p.x+x,p.z,.22)
	K.box(st,Transform3D(Basis(),p+Vector3.UP*3.8),Vector3(7.8,3.,.19),PALE)
	K.box(st,Transform3D(Basis(),p+Vector3(0,3.8,.11)),Vector3(7.54,2.76,.065),SEA)
	var board := MeshInstance3D.new()
	board.mesh = K.finish(st)
	root.add_child(board)
	for i in 2:
		var caption := Label3D.new()
		caption.position = p+Vector3(0,4.24-i*1.15,.17)
		caption.render_priority = 12
		caption.font_size = 96
		caption.pixel_size = .009 if i==0 else .0045
		caption.text = row[i+1]
		caption.outline_size = 0
		caption.modulate = PALE
		caption.visibility_range_end = 235.
		root.add_child(caption)


static func _catchers(st: SurfaceTool,base: float) -> void:
	for i in 5:
		var p := site(base+i*53.,(-1. if i%2 else 1.)*(23.+i*4.))
		var top := p+Vector3.UP*(15.+i*2.)
		K.limb(st,p,top,1.3,.47,9,IRON)
		Solids.add(p.x,p.z,1.4)
		K.cylinder(st,Transform3D(Basis(),p),3.1,3.1,4.,10,SEA,PALE)
		K.cylinder(st,Transform3D(Basis(),top),1.4,8.,5.,12,RUST,IRON)
		for j in 12:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/12.)
			K.beam(st,top-Vector3.UP*2.,top+ray*8.21+Vector3.UP*5.3,.21,PALE)
			K.beam(st,top+ray*8.+Vector3.UP*5.,top+ray.rotated(Vector3.UP,PI/6.)*8.+Vector3.UP*5.,.34,SEA)


static func _viaduct(st: SurfaceTool,base: float) -> void:
	var z := base+130.
	var p := Route.point(z)
	for i in range(-5,6):
		if i==2: continue
		var top := p+Vector3(i*22.,14.,0)
		K.box(st,Transform3D(Basis(),top),Vector3(21.95,1.86,8.),Color("95614e"))
		for s: float in [-1.,1.]:
			var foot := top+Vector3(s*10.,0.,0.)
			K.limb(st,foot-Vector3.UP*16.,foot,1.05,1.35,8,Color("8a634e"))
			Solids.add(foot.x,foot.z,1.35)
			K.beam(st,top+Vector3(-11,1.,s*3.95),top+Vector3(11,1.,s*3.95),.48,PALE)


static func _train(st: SurfaceTool,base: float) -> void:
	for i in 17:
		var z := base+i*17.
		var at := site(z,-21.)
		var frame := Transform3D(Basis.looking_at(Route.forward(z)),at)
		Solids.add(at.x,at.z,2.25)
		# Tie each wheelset to a short length of track above the uneven drift.
		for end in [-1.,1.]:
			K.box(st,frame.translated_local(Vector3(0,-1.62,end*5.4)),Vector3(3.93,3.1,4.44),Color("835137"))
			K.box(st,frame.translated_local(Vector3(0,-.13,end*5.4)),Vector3(4.18,.21,4.6),IRON)
		K.box(st,frame.translated_local(Vector3(0,1.,0)),Vector3(4.,.7,16.5),IRON)
		if i%4==1:
			K.limb(st,at+Vector3.UP*3.1-Route.forward(z)*7.,at+Vector3.UP*3.1+Route.forward(z)*7.,1.94,1.94,14,PALE)
		else:
			K.box(st,frame.translated_local(Vector3(0,3.22,0)),Vector3(3.88,3.9,15.9),SEA if i%3 else RUST)
			for j in 15:
				K.box(st,frame.translated_local(Vector3(1.98,3.22,j-7)),Vector3(.13,3.83,.17),IRON)
		for wheel_z in [-6.2,-4.6,4.6,6.2]:
			K.limb(st,frame*Vector3(-2.,.57,wheel_z),frame*Vector3(2.,.57,wheel_z),.65,.65,9,IRON)


static func _wind(parent: Node3D,base: float) -> void:
	for i in 4:
		var p := site(base+i*72.,(1. if i%2 else -1.)*(22.+i*5.))
		var mill := preload("res://assets/models/windpump.glb").instantiate() as Node3D
		mill.position = p
		mill.rotation.y = i*1.7
		mill.scale = Vector3.ONE*(1.4+i*.35)
		for detail in mill.find_children("*","MeshInstance3D",true,false): detail.visibility_range_end = 425.
		parent.add_child(mill)
		Solids.add(p.x,p.z,1.85)
