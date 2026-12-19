extends RefCounted

const Kit := preload("res://game/world/mesh_kit.gd")
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const Solids := preload("res://game/world/solids.gd")


static func build() -> MeshInstance3D:
	var st := Kit.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9042
	# Each grouping frames an approach. Leave the view of the liner and ribs open.
	for group in [[620,-54,17],[568,44,23],[510,-67,29],[403,58,21],[278,75,28],[115,-147,27],[42,59,16],[-67,-49,14],[-219,65,32],[-345,-110,48],[-532,72,24],[-628,-71,36],[-770,91,42]]:
		var z := float(group[0])
		var offset := float(group[1])
		for i in 4:
			var station := z + i*10.5
			var p := Route.point(station) + Route.right(station)*(offset+rng.randf_range(-6,6))
			p.y = Ground.height(p.x,p.z)-3.0
			var height := float(group[2])*float([1.0,.57,.86,.38][i])
			var radius := height*rng.randf_range(.18,.35)
			Solids.add(p.x,p.z,radius)
			var angle := rng.randf_range(0,TAU)
			var axis := Basis(Vector3.UP,angle).scaled(Vector3(1,1,1.38))
			var base := p
			for band in [[.35,1.42,.92,"993e32"],[.06,.96,.91,"e79853"],[.32,.9,.67,"b95735"],[.17,.68,.60,"d5743c"],[.10,.79,.72,"984035"]]:
				var span := height*float(band[0])
				Kit.cylinder(st,Transform3D(axis,base),radius*float(band[1]),radius*float(band[2]),span,7,Color(band[3]),Color("ecac63"))
				base.y += span
	# Wind-blown pockets of scree and agave break up the flat verge.
	for i in 135:
		var z := rng.randf_range(-100,720)
		if absf(z-470) < 20: continue
		var p := Route.point(z)+Route.right(z)*rng.randf_range(7.3,26.0)*(-1 if i%2 else 1)
		if Route.on_spur(p.x,p.z,5.): continue
		for j in rng.randi_range(3,8):
			var rock := p+Vector3(rng.randf_range(-1.2,1.2),0,rng.randf_range(-3.5,3.5))
			rock.y = Ground.height(rock.x,rock.z)-.03
			var size := rng.randf_range(.12,.54)
			Kit.cylinder(st, Transform3D(Basis(Vector3.UP,rng.randf_range(0,PI)),rock),size,.65*size,size*rng.randf_range(.35,.86),5,Color("b85f37"),Color("e59f5f"))
		p.y = Ground.height(p.x,p.z)
		for k in 8:
			var s := Vector3.RIGHT.rotated(Vector3.UP,TAU*k/8.0)
			var tip := p+s*rng.randf_range(.25,.67)+Vector3.UP*rng.randf_range(.38,1.22)
			Kit.limb(st,p,tip,.115,.005,4,Color("425749") if k%2 else Color("777747"))
	var node := MeshInstance3D.new()
	node.mesh = Kit.finish(st)
	for site in [[660,28],[533,-26],[432,30],[243,35],[80,34],[-35,-32],[-281,34],[-601,-36]]:
		var pump := preload("res://assets/models/windpump.glb").instantiate() as Node3D
		var p := Route.point(site[0])+Route.right(site[0])*float(site[1])
		p.y = Ground.height(p.x,p.z)-.6
		pump.position = p
		pump.rotation.y = float(site[0])*.014
		for detail in pump.find_children("*","MeshInstance3D",true,false):
			detail.visibility_range_end = 260.
		node.add_child(pump)
		Solids.add(p.x,p.z,1.18)
	# Shuttered motor courts along the long dry stretch. One mesh per stop.
	for site in [[-248.,-24.,"LOW TIDE"],[-534.,21.,"MOTEL 09"],[-719.,-26.,"LAST WATER"]]:
		var stop := Kit.begin()
		var at := Route.point(site[0])+Route.right(site[0])*float(site[1])
		at.y = Ground.height(at.x,at.z)
		var facing := Basis.looking_at(Route.right(site[0])*signf(site[1]),Vector3.UP)
		var xf := Transform3D(facing,at)
		var teal := Color("376362")
		var cream := Color("e9bd81")
		var rust := Color("873727")
		for i in range(-2,3):
			var unit := xf.translated_local(Vector3(i*5.2,0,0))
			Kit.box(stop,unit.translated_local(Vector3(0,.4,0)),Vector3(5.1,5.4,5.),cream)
			Kit.box(stop,unit.translated_local(Vector3(0,3.19,.6)),Vector3(5.24,.28,6.6),teal)
			Kit.box(stop,unit.translated_local(Vector3(-1.36,1.,2.54)),Vector3(1.36,2.4,.13),rust)
			Kit.box(stop,unit.translated_local(Vector3(.82,1.52,2.54)),Vector3(2.21,1.36,.14),Color("292631"))
			for j in 3:
				var board := unit.translated_local(Vector3(.82,1.09+j*.41,2.63))
				board.basis *= Basis(Vector3.BACK,.13*sin(i+j*4.))
				Kit.box(stop,board,Vector3(2.38,.19,.09),Color("a96f46"))
			Kit.beam(stop,unit*Vector3(2.41,-1.,3.7),unit*Vector3(2.41,3.23,3.7),.14,rust)
			Solids.add(unit.origin.x,unit.origin.z,3.1)
		var sign_xf := xf.translated_local(Vector3(0,5.12,1.8))
		Kit.box(stop,sign_xf,Vector3(10.,2.42,.28),rust)
		for x in [-3.,3.]:
			Kit.beam(stop,sign_xf*Vector3(x,-2.,0),sign_xf*Vector3(x,0,0),.25,teal)
		var court := MeshInstance3D.new()
		court.mesh = Kit.finish(stop)
		node.add_child(court)
		var sign_text := Label3D.new()
		sign_text.text = site[2]
		sign_text.transform = sign_xf.translated_local(Vector3(0,0,.17))
		sign_text.pixel_size = .014
		sign_text.font_size = 98
		sign_text.visibility_range_end = 155.
		sign_text.modulate = cream
		node.add_child(sign_text)
	# Face the tank toward drivers rounding the first bend.
	var tower := preload("res://assets/models/water_tower.glb").instantiate() as Node3D
	var base := Route.point(597.0) - Route.right(597.0)*12.0
	base.y = Ground.height(base.x,base.z)
	tower.position = base
	tower.rotation.y = .43
	node.add_child(tower)
	for line in [["WATER   09",9.71,2.59,.56],["HIGH WATER    /    SUMMER 9",5.89,2.11,.226],["PUMP DRY",3.33,2.32,.65]]:
		var paint := Label3D.new()
		paint.render_priority = 12
		paint.text = line[0]
		paint.font_size = 96
		paint.pixel_size = float(line[3])/96.0
		paint.outline_size = 0
		paint.modulate = Color("efdaa5")
		paint.position = Vector3(0,line[1],line[2])
		paint.double_sided = false
		tower.add_child(paint)
	for x in [-2.0,0.0,2.0]:
		for z in [-2.0,0.0,2.0]:
			var pos := tower.transform*Vector3(x,0,z)
			Solids.add(pos.x,pos.z,1.15)
	# Two evacuated stops on Route Nine. Keep buildings outside the driving lane.
	for site in [[551.0,-1.0,"SUNSET","NO VACANCY"],[374.0,1.0,"FERRY","CLOSED"]]:
		var z: float = site[0]
		var side: float = site[1]
		for i in 2:
			var rooms := preload("res://assets/models/motor_court.glb").instantiate() as Node3D
			var station := z - i*14.8
			var p := Route.point(station)+Route.right(station)*side*(16.3+i*1.4)
			p.y = Ground.height(p.x,p.z)-.16
			rooms.position = p
			rooms.rotation.y = -side*(1.38+i*.15)
			node.add_child(rooms)
			for x in [-5.0,-2.5,0.0,2.5,5.0]:
				for depth in [-1.0,1.45]:
					var spot := rooms.transform*Vector3(x,0,depth)
					Solids.add(spot.x,spot.z,1.55)
			for x in [-6.1,-1.93,2.27,6.12]:
				var post := rooms.transform*Vector3(x,0,3.17)
				Solids.add(post.x,post.z,.14)
		if side > 0:
			var office := preload("res://assets/models/ticket_office.glb").instantiate() as Node3D
			var stop := Route.point(z+7.)+Route.right(z+7.)*12.
			stop.y = Ground.height(stop.x,stop.z)
			office.position = stop
			office.rotation.y = -.82
			node.add_child(office)
			for x in [-1.,1.]:
				var corner := office.transform*Vector3(x,0,.3)
				Solids.add(corner.x,corner.z,1.46)
			for j in 2:
				var sign_text := Label3D.new()
				sign_text.text = "TICKETS" if j==0 else "NO SAILINGS"
				sign_text.position = Vector3(0,2.98,1.38) if j==0 else Vector3(0,1.97,1.45)
				sign_text.rotation.z = 0. if j==0 else .096
				sign_text.font_size = 80
				sign_text.pixel_size = .0048 if j==0 else .00315
				sign_text.modulate = Color("f5dca7")
				sign_text.outline_size = 0
				sign_text.double_sided = false
				sign_text.render_priority = 12
				office.add_child(sign_text)
		var signpost := preload("res://assets/models/motel_sign.glb").instantiate() as Node3D
		var anchor := Route.point(z+12.)+Route.right(z+12.)*side*11.6
		anchor.y = Ground.height(anchor.x,anchor.z)
		signpost.position = anchor
		signpost.rotation.y = -.31*side
		node.add_child(signpost)
		Solids.add(anchor.x,anchor.z,.38)
		for j in 2:
			var lettering := Label3D.new()
			lettering.text = site[2+j]
			lettering.render_priority = 12
			lettering.font_size = 96
			lettering.pixel_size = .011 if j==0 else .0049
			lettering.outline_size = 0
			lettering.modulate = Color("f7d589")
			lettering.rotation.z = -.085
			lettering.position = Vector3(.33,5.42,.29) if j==0 else Vector3(.193,3.816,.16)
			lettering.double_sided = false
			signpost.add_child(lettering)
	return node
