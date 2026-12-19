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
	for group in [[620,-54,17],[568,44,23],[510,-67,29],[403,58,21],[278,75,28],[115,-73,27],[42,59,16],[-67,-49,14]]:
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
	for site in [[660,28],[533,-26],[432,30],[243,-35],[80,34],[-35,-32]]:
		var pump := preload("res://assets/models/windpump.glb").instantiate() as Node3D
		var p := Route.point(site[0])+Route.right(site[0])*float(site[1])
		p.y = Ground.height(p.x,p.z)-.6
		pump.position = p
		pump.rotation.y = float(site[0])*.014
		node.add_child(pump)
		Solids.add(p.x,p.z,1.18)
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
	return node
