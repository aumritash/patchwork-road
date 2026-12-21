extends Node3D
const Cab := preload("res://game/vehicle/cockpit.gd")
const Kit := preload("res://game/world/mesh_kit.gd")
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const SITES := [
	[3668.,-1.,"STARLITE","Start the projector","Last show. One ticket sold. Two shadows on the screen."],
	[2865.,1.,"BUS 17","Enter Bus 17","Mum, the yellow bus is home until our street comes back. I saved your seat."],
	[1472.,1.,"WX 04","Descend into the weather station",""],
	[812.,-1.,"KID FM","Tune June’s frequency","Same brass key. Same scratch down the middle. June used this transmitter."],
	[-1088.,-1.,"CONVOY","Read the frozen manifest","Four seats. Three coats. In the margin someone keeps writing your name."],
	[-1291.,1.,"07","Try June’s key in the other truck","The key still fits. There’s salt on the floor and the motor is warm."]]
var game
var roots: Array[Node3D] = []
var warned := {}
var room := StaticBody3D.new()
var below := false
var exit_point := Vector3.ZERO
var sun_disk: MeshInstance3D
var train := Node3D.new()
var flood: OmniLight3D
var twin
var time := 0.
var tower: MeshInstance3D
var back_yaw := 0.

func box(st:SurfaceTool,p:Vector3,sz:Vector3,hex:String) -> void:
	Kit.box(st,Transform3D(Basis(),p),sz,Color(hex))

func collider(root:Node3D,at:Vector3,sz:Vector3) -> void:
	var wall := StaticBody3D.new()
	root.add_child(wall)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = sz
	wall.add_child(shape)
	wall.position = at

func setup(scene) -> void:
	game = scene
	for i in SITES.size(): _build(i)
	_shelter()
	game.player.interacted.connect(_visit)

func _build(i:int) -> void:
	var spec: Array = SITES[i]
	var z: float = spec[0]
	var side: float = spec[1]
	var r := Node3D.new()
	add_child(r)
	roots.append(r)
	var pos := Route.point(z)+Route.right(z)*side*(13. if i!=5 else 11.)
	for j in 20:
		if game.solids.query(pos.x,pos.z,2.55).is_empty(): break
		z -= 3.
		pos = Route.point(z)+Route.right(z)*side*(13. if i!=5 else 11.)
	pos.y = Ground.height(pos.x,pos.z)
	r.position = pos
	r.rotation.y = Basis.looking_at(Route.forward(z)).get_euler().y-side*.92
	var st := Kit.begin()
	var point := Vector3(0,1.25,1.42)
	var size := Vector3(3.,2.4,2.)
	match i:
		0:
			size = Vector3(9.7,7.,.35)
			box(st,Vector3(0,4.45,0),Vector3(10.,5.9,.28),"532e29")
			box(st,Vector3(0,7.69,0),Vector3(9.,.72,.24),"a5432e")
			Cab.legend(r,"STARLITE     /     LAST SHOW",Vector3(0,7.69,.145),.37,Cab.BONE)
			for s in [-1.,1.]:
				box(st,Vector3(4.51*s,1.12,0),Vector3(.29,4.91,.23),"412829")
			var film := Kit.begin()
			box(film,Vector3(0,4.48,.16),Vector3(9.61,5.41,.056),"e9b16b")
			for j in 17:
				var h := .46+1.3*absf(sin(j*1.14))
				box(film,Vector3((j-8)*.56,1.9+h*.5,.205),Vector3(.57,h,.024),"924434")
			box(film,Vector3(0,2.01,.29),Vector3(9.6,.39,.027),"3b3033")
			film_mesh = Cab.mesh(r,"Film",film,true)
			beam = SpotLight3D.new()
			r.add_child(beam)
			beam.position = Vector3(0,1.6,4.)
			beam.rotation.x = .54
			beam.spot_range = 9.
			beam.light_color = Color("ffda94")
			film = Kit.begin()
			Kit.limb(film,Vector3.ZERO,Vector3.BACK*.038,.93,.93,25,Color("ffeaad"))
			sun_disk = Cab.mesh(r,"Summer sun",film,true)
			r.add_child(train)
			film = Kit.begin()
			for j in 4:
				box(film,Vector3(-.76*j,0,0),Vector3(.704,.52,.1),"352735")
				for s in [-1.,1.]:
					box(film,Vector3(-.76*j+.158*s,.02,.069),Vector3(.17,.19,.025),"f3bf62")
			box(film,Vector3(.14,.29,0),Vector3(.33,.38,.11),"352735")
			Cab.mesh(train,"Train",film,true)
			box(st,Vector3(0,.61,1.08),Vector3(.89,1.43,.45),"364849")
			Cab.legend(r,"ADMIT ONE",Vector3(0,1.1,1.33),.088,Cab.BONE)
		1:
			size = Vector3(8.61,2.88,2.17)
			box(st,Vector3(0,1.72,0),size,"c88623")
			box(st,Vector3(0,3.19,0),Vector3(8.68,.22,2.22),"e9c775")
			box(st,Vector3(0,1.32,1.11),Vector3(8.61,.17,.056),"3c3331")
			for j in 8:
				var x := (j-3.5)*1.01
				box(st,Vector3(x,2.33,1.1),Vector3(.89,1.02,.04),"223f47")
				box(st,Vector3(x-.28,2.35,1.15),Vector3(.24,1.02,.04),"b85936")
				box(st,Vector3(x,2.32,1.16),Vector3(.94,.051,.034),"4f3833")
			for s in [-1.,1.]:
				Kit.limb(st,Vector3(s*2.77,.54,-1.24),Vector3(s*2.77,.54,1.27),.65,.65,14,Cab.INK)
				Kit.limb(st,Vector3(s*2.77,.54,1.27),Vector3(s*2.77,.54,1.3),.31,.31,10,Cab.BRASS)
			box(st,Vector3(0,1.28,1.32),Vector3(.92,.53,.32),"a53324")
			Cab.legend(r,"17    /    HOME",Vector3(0,1.26,1.49),.089,Cab.BONE)
			box(st,Vector3(2.9,3.82,0),Vector3(.32,1.36,.37),"3f3932")
		2:
			size = Vector3(3.6,1.8,2.25)
			box(st,Vector3(0,.26,0),Vector3(3.6,2.24,2.25),"735d4b")
			box(st,Vector3(0,.71,1.15),Vector3(1.23,1.51,.12),"286169")
			for j in 6:
				box(st,Vector3(0,.35+j*.135,1.23),Vector3(.71,.048,.07),"d09443")
			Kit.beam(st,Vector3(0,1.27,0),Vector3(0,6.,0),.1,Cab.INK)
			for j in 3:
				var ray := Vector3.RIGHT.rotated(Vector3.BACK,j*TAU/3)
				Kit.limb(st,Vector3.UP*5.7,Vector3.UP*5.7+ray*1.77,.067,.027,6,Cab.BRASS)
				Kit.limb(st,Vector3.UP*5.7+ray*1.71,Vector3.UP*5.7+ray*1.71+Vector3.BACK*.35,.3,.07,8,Color("be5634"))
			Cab.legend(r,"WX   04",Vector3(0,1.28,1.23),.154,Cab.BONE)
		3:
			for s in [-1.,1.]:
				Kit.beam(st,Vector3(s*1.41,-.5,0),Vector3(0,13.,0),.17,Color("7d3527"))
			for j in 12:
				var arm := (12.-j)*.116*(1. if j%2 else -1.)
				Kit.beam(st,Vector3(arm,j,0),Vector3(-arm,j+1,0),.09,Cab.BONE)
			for j in 5: box(st,Vector3(0,10.7+j*.48,0),Vector3(4.5-j*.7,.11,.116),"4a3532")
			var blink := Kit.begin()
			box(blink,Vector3(0,13.2,0),Vector3(.31,.42,.34),"ff5521")
			tower = Cab.mesh(r,"Signal",blink,true)
			box(st,Vector3(0,.64,.74),Vector3(1.4,1.64,1.),"275351")
			Cab.legend(r,"KID   FM",Vector3(0,1.15,1.26),.155,Cab.BONE)
		4:
			size = Vector3(2.6,2.44,5.)
			for j in 3:
				var a := Vector3((j-1)*4.34,0,-1.2)
				box(st,a+Vector3.UP*1.24,Vector3(2.6,2.34,4.92),"324156")
				box(st,a+Vector3.UP*2.47,Vector3(2.81,.26,5.16),"d0d8db")
				box(st,a+Vector3(0,1.22,2.49),Vector3(2.13,2.1,.05),"111d2e")
				for s in [-1.,1.]:
					var xf := Transform3D(Basis(Vector3.UP,-s*1.31),a+Vector3(s*1.34,1.23,3.05))
					Kit.box(st,xf,Vector3(1.2,2.2,.075),Color("51708a"))
					box(st,a+Vector3(s*.84,.46,2.57),Vector3(.31,.15,.06),"ce562d")
				if j!=1: collider(r,a+Vector3.UP,size)
			Cab.legend(r,"COUNT AGAIN",Vector3(0,1.73,1.37),.158,Cab.BONE)
		5:
			size = Vector3(2.99,4.,12.)
			box(st,Vector3(0,.76,6.71),Vector3(1.46,1.01,.27),"573331")
			var marker := OmniLight3D.new()
			r.add_child(marker)
			marker.position = Vector3(-1.61,3.94,7.65)
			marker.light_color = Color("ffd295")
			marker.light_energy = 3.9
			marker.omni_range = 7.3
			var bulb := Kit.begin()
			box(st,Vector3(-1.61,1.71,6.74),Vector3(.09,4.4,.09),"44362d")
			box(bulb,Vector3(-1.61,3.86,6.74),Vector3(.25,.27,.25),"ffc76c")
			Cab.mesh(r,"Deck lantern",bulb,true)
			Cab.legend(r,"07   /   CAR DECK",Vector3(0,1.,6.86),.109,Cab.BONE)
			point = Vector3(0,1.25,6.83)
	Cab.mesh(r,"Landmark",st)
	collider(r,Vector3(0,size.y*.5,0),size)
	game.solids.add(Vector3(pos.x,pos.z,minf(3.,size.x*.5)))
	if i in [0,1,4]:
		for j in 3:
			var rack = game.breakables._prop(z+7.+j*2.,int(side),6.85)
			for x in [-.55,.55]:
				game.breakables._piece(rack,Vector3(x,.58,0),Vector3(.13,1.21,.13),Color("603d30"))
			for h in [.47,.98]:
				game.breakables._piece(rack,Vector3(0,h,0),Vector3(1.58,.19,.083),Color("ce8645"))
	var id := "aside%d"%i
	var target := {"id":id,"pos":r.to_global(point),"frame":"world","modes":["WORLD"],"radius":1.24,"reach":3.61,"prompt":spec[3]}
	game.player.interactables.append(target)
	r.hide()

func _shelter() -> void:
	add_child(room)
	room.position = roots[2].position+Vector3.UP*500.
	var st := Kit.begin()
	for s in [-1.,1.]:
		for pair in [[Vector3(3.*s,1.5,0),Vector3(.2,3.,6.)],[Vector3(0,1.5,3.*s),Vector3(6.,3.,.2)],[Vector3(0,1.5+1.6*s,0),Vector3(6.,.2,6.)]]:
			box(st,pair[0],pair[1],"334543")
			collider(room,pair[0],pair[1])
		box(st,Vector3(.43*s,1.5,2.76),Vector3(.1,3.,.12),"da8334")
		for j in 6:
			box(st,Vector3(2.85*s,1.5,j-2.5),Vector3(.09,3.,.09),"17282d")
	for i in 9: box(st,Vector3(0,.21+i*.32,2.74),Vector3(.86,.054,.09),"c88449")
	box(st,Vector3(0,.51,-2.35),Vector3(3.,1.,1.),"895a38")
	collider(room,Vector3(0,.51,-2.35),Vector3(3.,1.,1.))
	box(st,Vector3(0,1.04,-2.14),Vector3(.82,.055,.5),"ffe6ab")
	for i in 5:
		box(st,Vector3(-1.1,1.055+.093*i,-2.47),Vector3(.49,.086,.52),"9e4431" if i%2 else "977657")
		box(st,Vector3(-1.1,1.055+.093*i,-2.201),Vector3(.31,.042,.01),"f5ddaf")
	box(st,Vector3(1.09,1.36,-2.41),Vector3(.67,.7,.56),"172d31")
	for j in 5:
		box(st,Vector3(1.09,1.21+.062*j,-2.12),Vector3(.49,.028,.021),"647f73")
	Kit.limb(st,Vector3(1.26,1.65,-2.4),Vector3(1.57,2.31,-2.4),.014,.01,6,Cab.BONE)
	for j in 17:
		var h := .28+.5*absf(cos(j*.54))
		box(st,Vector3(.152*(j-8),1.26+h*.5,-2.85),Vector3(.121,h,.04),"d68542")
	Cab.legend(room,"WX  04     /     NIGHT LOG",Vector3(0,2.37,-2.77),.167,Cab.BONE)
	var exit_label := Cab.legend(room,"UP   /   ROAD",Vector3(0,2.16,2.61),.17,Cab.BONE)
	exit_label.rotation.y = PI
	Cab.mesh(room,"Weather office",st)
	flood = OmniLight3D.new()
	room.add_child(flood)
	flood.position = Vector3(0,2.67,-.43)
	flood.light_color = Color("ffce8c")
	flood.light_energy = 3.
	flood.omni_range = 7.
	room.hide()
	for item in [["wx_exit",Vector3(0,1.44,2.62),"Return to the road"],["wx_book",Vector3(0,1.12,-2.12),"Read the night log"]]:
		game.player.interactables.append({"id":item[0],"pos":room.to_global(item[1]),"frame":"world","modes":["WORLD"],"radius":1.,"reach":3.2,"prompt":item[2]})

func _visit(id:String) -> void:
	var p = game.player
	var d = game.director
	if below and id.begins_with("aside"): return
	if id=="inside_exit" and inside>=0:
		cabins[inside].hide()
		inside = -1
		id = "wx_exit"
	if id=="inside_find" and inside>=0:
		if inside==1: create_tween().tween_property(drawer,"position:z",-2.18,.36)
		id = "aside%d"%inside
	elif id in ["aside1","aside5"] and not below:
		if absf(game.marge.speed)>.5:
			game.hud.hint("Park Marge first.")
			return
		inside = 1 if id=="aside1" else 5
		below = true
		exit_point = p.global_position
		back_yaw = p.yaw
		var c := _interior(inside)
		c.show()
		p._place(c.to_global(Vector3(0,.09,2.31)))
		p.yaw = 0.
		p.pitch = -.09
		game.sound.cue("bolt")
		game.hud.hint("The back door is behind you. Walk down the aisle.",4.)
		return
	if id=="wx_exit" and below:
		p._place(exit_point)
		p.yaw = back_yaw+PI
		p.pitch = -.08
		game.hud.hint("",0.)
		room.hide()
		below = false
		game.sound.cue("bolt")
		return
	if id=="aside2" and not below:
		if absf(game.marge.speed)>.5:
			game.hud.hint("Park Marge before going down.")
			return
		exit_point = p.global_position
		back_yaw = p.yaw
		below = true
		room.show()
		p._place(room.to_global(Vector3(0,.08,.77)))
		p.yaw = 0.
		p.pitch = -.21
		game.sound.cue("bolt")
		game.hud.hint("Weather office   /   The ladder behind you leads back up.",4.)
		return
	if id=="wx_book" and below: id = "aside2"
	elif not id.begins_with("aside") or (below and inside<0): return
	var i := id.trim_prefix("aside").to_int()
	if i<0 or i>=SITES.size(): return
	var note: String = SITES[i][4]
	if i==2: note = "02.11   Two engines on the recorder. One set of tyre marks. I locked the hatch."
	if i==4 and d.facts.wally=="rosa": note = "Four seats. Three coats. Rosa signed out tomorrow morning."
	if i==5:
		if twin: twin.ignite()
		if d.facts.has("token"):
			note = "My %s, worn smooth. The engraving says Summer 41. That’s next year."%game.story_props.NAMES[d.facts.token]
		game.sound.cue("static")
	if i==0:
		reel_time = 0.
		game.sound.cue("ratchet")
	if not d.facts.has(id):
		d.facts[id] = note
		game.run.scrap += 2
		game.run.recovered += 2
		game.sound.cue("bolt")
		game.story_props.restore()
		note += "   /   "+["Reel saved","Woven blanket","Grip meter fitted","Relay tuned","Emergency fuel","The key fits"][i]
		if i==4: game.marge.fuel = minf(100.,game.marge.fuel+12.)
		if i==3 and not game.hud.talking(): game.hud.caption("JUNE",d.SB1[1])
	game.hud.hint(note,7.)

func _process(dt:float) -> void:
	time += dt
	for i in roots.size():
		var r := roots[i]
		var dist: float = game.marge.position.z-r.position.z
		r.visible = absf(dist)<235. or r.position.distance_squared_to(game.player.global_position)<40000.
		if not r.visible: continue
		if dist>50. and dist<114. and not warned.has(i) and game.director.beat in ["route","pre_chase","frostwood","to_end"] and not game.hud.talking() and not game.hud.asking():
			warned[i] = true
			game.hud.hint("%s    /    %s    ·    Stop to explore"%[SITES[i][2],"Left" if SITES[i][1]<0 else "Right"],3.)
		match i:
			0:
				var on:bool = game.director.facts.has("aside0")
				film_mesh.visible = on
				sun_disk.visible = on
				train.visible = on
				beam.visible = on
				if not on: continue
				reel_time += dt
				beam.light_energy = 2.6+.11*sin(time*25.)
				var t := fmod(reel_time,11.)/11.
				sun_disk.position = Vector3(-2.9,5.99-t*1.11,.247)
				train.position = Vector3(lerpf(-4.38,4.37,t),2.49,.36)
				train.scale.x = minf(1.,t*3.45)+.001
			3: tower.visible = fmod(time,1.83)<.25
			5:
				if twin==null:
					twin = preload("res://game/demo/double.gd").new()
					r.add_child(twin)
					twin.setup(game)
					twin.transform = Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
					twin.reset_physics_interpolation()
					if game.director.facts.has("aside5"): twin.ignite()

var cabins := {}
var inside := -1
var relic
var reel_time := 0.
var film_mesh:MeshInstance3D
var drawer:Node3D
var beam:SpotLight3D

func _interior(i:int) -> Node3D:
	if cabins.has(i): return cabins[i]
	var bus := i==1
	var c := Node3D.new()
	add_child(c)
	c.position = roots[i].position+Vector3.UP*500.
	cabins[i] = c
	var st := Kit.begin()
	var trim := "bf7530" if bus else "48545d"
	for s in [-1.,1.]:
		for pair in [[Vector3(1.54*s,1.33,0),Vector3(.18,2.66,7.)],[Vector3(0,1.33,s*3.5),Vector3(3.,2.66,.18)],[Vector3(0,1.33+1.43*s,0),Vector3(3.,.2,7.)]]:
			box(st,pair[0],pair[1],"6c4535" if bus else "2d353c")
			collider(c,pair[0],pair[1])
		for j in 6:
			var z := (j-2.5)*1.09
			box(st,Vector3(1.42*s,1.78,z),Vector3(.084,1.03,1.057),trim)
			box(st,Vector3(1.37*s,1.78,z),Vector3(.046,.92,.96),"dba359" if bus else "233545")
			box(st,Vector3(1.33*s,1.89,z),Vector3(.08,.04,.97),"292636")
			for k in 3:
				box(st,Vector3(1.31*s,1.82,z-.44+k*.065),Vector3(.089,1.11,.056),"a0422b" if bus else "52616b")
			box(st,Vector3(1.03*s,2.4,z),Vector3(.62,.068,1.09),trim)
		for j in 2:
			var z := .23+j*1.19
			box(st,Vector3(s, .31,z),Vector3(.68,.56,.88),"412f2e")
			box(st,Vector3(s,.67,z),Vector3(.72,.18,.92),"447370" if bus else "6e4734")
			box(st,Vector3(s,1.,z+.39),Vector3(.72,.71,.16),"325c5d" if bus else "754332")
			collider(c,Vector3(s,.59,z),Vector3(.69,1.18,.92))
		Kit.beam(st,Vector3(s*.49,0,3.3),Vector3(s*.49,2.25,3.3),.064,Cab.BRASS)
	for j in 17: box(st,Vector3(0,.009,j*.405-3.24),Vector3(1.24,.018,.377),"8d573e" if bus else "393b3f")
	box(st,Vector3(0,1.14,3.36),Vector3(.91,2.27,.065),trim)
	var signpost := Cab.legend(c,"OUT",Vector3(0,1.62,3.31),.164,Cab.BONE)
	signpost.rotation.y = PI
	box(st,Vector3(.34,.51,-2.75),Vector3(2.11,1.,.75),trim)
	collider(c,Vector3(.34,.55,-2.75),Vector3(2.11,1.1,.75))
	box(st,Vector3(0,1.84,-3.37),Vector3(2.75,1.19,.072),"92a493" if bus else "121d2c")
	box(st,Vector3(0,1.84,-3.28),Vector3(.07,1.25,.08),trim)
	var prop := Kit.begin()
	if bus:
		for j in 6:
			box(st,Vector3(.94,1.06+j*.087,-2.86),Vector3(.55,.083,.53),"256662" if j%2 else "d88532")
		for j in 7:
			var a := Vector3(-1.31+.42*j,2.15+.038*pow(j-3,2),-3.16)
			if j>0: Kit.beam(st,a,a+Vector3(-.42,.038*(7-2*j),0),.022,Cab.INK)
			Kit.limb(st,a,a-Vector3.UP*.134,.059,.081,9,Color("ffdf86"))
		box(prop,Vector3.ZERO,Vector3(.85,.27,.52),"633b2e")
		box(prop,Vector3(0,0,.28),Vector3(.28,.039,.06),"f2c46a")
		drawer = Cab.mesh(c,"Letters",prop)
		drawer.position = Vector3(.19,.84,-2.55)
		Cab.legend(drawer,"MUM",Vector3(.28,.056,.27),.057,Cab.BONE)
	else:
		for j in 4:
			Kit.limb(st,Vector3(-.54+j*.239,1.19,-2.96),Vector3(-.54+j*.239,1.19,-2.79),.107,.107,14,Cab.INK)
			Kit.beam(st,Vector3(-.54+j*.239,1.19,-2.78),Vector3(-.58+j*.239,1.25,-2.78),.009,Cab.BONE)
		for j in 20:
			var a := Vector3(cos(j*TAU/20.)*.36,sin(j*TAU/20.)*.36,0)
			Kit.beam(st,Vector3(-.83,1.19,-2.14)+a,Vector3(-.83,1.19,-2.14)+a.rotated(Vector3.BACK,TAU/20.),.049,Cab.INK)
		Kit.beam(st,Vector3(-.83,1.19,-2.14),Vector3(-.83,.7,-2.82),.09,Cab.INK)
		Kit.beam(st,Vector3(-1.19,1.19,-2.14),Vector3(-.47,1.19,-2.14),.055,Cab.INK)
		box(st,Vector3(.57,1.12,-2.52),Vector3(.63,.17,.32),"593e35")
		var item:int = game.director.facts.get("token",0)
		relic = game.story_props.object(c,item,Vector3(.57,1.214,-2.52),true)
		relic.scale *= 1.44
		Cab.legend(c,"KID    /    SUMMER  41",Vector3(.57,1.118,-2.35),.044,Cab.BONE)
	Cab.mesh(c,"Coachwork",st)
	var lamp := OmniLight3D.new()
	c.add_child(lamp)
	lamp.position = Vector3(.11,2.29,-1.19)
	lamp.omni_range = 7.
	lamp.light_energy = 3.9
	lamp.light_color = Color("ffc277" if bus else "97caff")
	var label := "Open the letter drawer" if bus else "Read the engraving"
	for spec in [["inside_exit",Vector3(0,1.5,3.23),"Back outside"],["inside_find",Vector3(.32,1.13,-2.36),label]]:
		game.player.interactables.append({"id":spec[0],"pos":c.to_global(spec[1]),"frame":"world","modes":["WORLD"],"radius":1.01,"reach":2.91,"prompt":spec[2]})
	return c
