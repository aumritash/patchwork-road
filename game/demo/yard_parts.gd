extends Node3D
## Camp fabrication. Each purchase builds a mesh on the truck and a driving or crew benefit.
const Kit := preload("res://game/world/mesh_kit.gd")
const Cab := preload("res://game/vehicle/cockpit.gd")
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const NAMES := ["Snow blade","Low gearing","Galley rack","Wren’s radio station","Recovery drum"]
const BENEFITS := ["Clear snow and soften frontal impacts","More pull and less wheelspin off road","A fresh meal at each camp","Wren tunes the lamps and scans for trouble","Pull Marge onto the road from a standstill"]
const COST := [2,2,1,3,2]
var game
var m
var fitted: Array = []
var bits: Array[Node3D] = []
var cable: MeshInstance3D
var anchor := Vector3.ZERO
var pull := 0.
var cargo := Node3D.new()
var weight := Vector2.ZERO
var vel := Vector2.ZERO
var hook := {"id":"recovery","frame":"rig","pos":Vector3(0,1.08,-5.16),"modes":["WORLD"],"prompt":"Set recovery line","radius":.45,"reach":2.65}
var previous := false
var beacon: MeshInstance3D

func box(st: SurfaceTool,at:Vector3,size:Vector3,c:String) -> void:
	Kit.box(st,Transform3D(Basis(),at),size,Color(c))

func setup(scene) -> void:
	game = scene
	m = game.marge
	m.body.add_child(self)
	for i in NAMES.size():
		var part := Node3D.new()
		bits.append(part)
		add_child(part)
		part.hide()
	var st := Kit.begin()
	for s in [-1.,1.]:
		Kit.box(st,Transform3D(Basis(Vector3.UP,-s*.32),Vector3(s*.77,.56,-5.43)),Vector3(1.68,.89,.12),Color("ad4a27"))
		Kit.box(st,Transform3D(Basis(Vector3.UP,-s*.32),Vector3(s*.77,.157,-5.49)),Vector3(1.71,.127,.16),Cab.INK)
		for j in 3:
			var spot := Vector3(s*(.21+j*.49),.57,-5.658+j*.16)
			Kit.beam(st,spot,spot+Vector3(0,.43,0),.061,Cab.BRASS)
		Kit.limb(st,Vector3(s*.44,.76,-4.73),Vector3(s*.61,.45,-5.45),.074,.074,9,Cab.INK)
		Kit.beam(st,Vector3(s*1.49,.49,-5.19),Vector3(s*1.49,1.85,-5.19),.035,Color("f6bf52"))
	Cab.mesh(bits[0],"Blade",st)
	st = Kit.begin()
	for s in [-1.,1.]:
		for j in 4:
			var x := Vector3(s*1.34,1.1,-3.06+j*2.27)
			Kit.limb(st,x,x+Vector3.RIGHT*s*.11,.166,.116,8,Color("a4462a"))
		for j in 6:
			Kit.beam(st,Vector3(s*1.25,1.43,-2.27+j*.12),Vector3(s*1.25,1.7,-2.21+j*.12),.039,Cab.BRASS)
	Cab.mesh(bits[1],"Drive housings",st)
	st = Kit.begin()
	box(st,Vector3(-1.07,3.09,2.15),Vector3(.31,.043,1.02),"764631")
	for j in 5:
		var point := Vector3(-1.062,3.12,1.78+j*.179)
		Kit.limb(st,point,point+Vector3.UP*.233,.07,.07,10,Color("207271") if j%2 else Color("ac492c"))
		Kit.limb(st,point+Vector3.UP*.082,point+Vector3.UP*.14,.072,.072,10,Cab.BONE)
	Kit.beam(st,Vector3(-.918,3.24,1.63),Vector3(-.918,3.24,2.68),.023,Cab.BRASS)
	Cab.mesh(bits[2],"Stores",st)
	st = Kit.begin()
	box(st,Vector3(1.16,2.97,5.52),Vector3(.15,.76,1.25),"364750")
	for j in 4:
		var pos := Vector3(1.06,2.86,5.12+j*.245)
		Kit.limb(st,pos,pos-Vector3.RIGHT*.044,.084,.079,10,Cab.BONE)
		Kit.beam(st,pos-Vector3.RIGHT*.052,pos+Vector3(-.052,.052,.043*sin(j*4.)),.008,Cab.INK)
		box(st,pos+Vector3(-.021,.226,0),Vector3(.04,.063,.17),"df9738")
	Kit.limb(st,Vector3(1.08,4.,5.92),Vector3(1.08,6.28,5.92),.05,.02,8,Cab.INK)
	for i in 4:
		Kit.beam(st,Vector3(.31,5.56+.19*i,5.92),Vector3(1.81,5.56+.19*i,5.92),.028,Cab.BRASS)
	Cab.mesh(bits[3],"Shortwave",st)
	Cab.legend(bits[3],"WREN   /   09",Vector3(1.064,3.26,5.49),.059,Cab.BONE).rotation.y = -PI*.5
	st = Kit.begin()
	box(st,Vector3(1.08,6.32,5.92),Vector3(.118,.09,.118),"ff5823")
	beacon = Cab.mesh(bits[3],"Beacon",st,true)
	st = Kit.begin()
	Kit.limb(st,Vector3(-.51,1.09,-5.06),Vector3(.51,1.09,-5.06),.14,.14,10,Cab.INK)
	for i in 18:
		var pt := Vector3(-.37+.041*i,1.09,-5.06)
		Kit.limb(st,pt,pt+Vector3.RIGHT*.032,.156,.156,10,Color("bea275"))
	Cab.mesh(bits[4],"Drum",st)
	st = Kit.begin()
	Kit.limb(st,Vector3.ZERO,Vector3.FORWARD,.027,.027,7,Cab.BRASS)
	cable = Cab.mesh(game,"Recovery",st)
	cable.hide()
	add_child(cargo)
	cargo.position = Vector3(-.91,2.39,6.11)
	st = Kit.begin()
	box(st,Vector3(0,.12,0),Vector3(.38,.24,.44),"744329")
	for s in [-1.,1.]:
		box(st,Vector3(0,.126,.116*s),Vector3(.393,.261,.044),"323a37")
	Cab.mesh(cargo,"Loose tools",st)
	_outfit()
	game.player.interacted.connect(_use)

func allowed(i:int) -> bool:
	return i>=0 and i<NAMES.size() and i not in fitted and game.marge.camping and game.run.scrap>=COST[i] and (i!=3 or game.director.facts.wren=="stay")

func fit(i:int) -> void:
	if not allowed(i): return
	game.run.scrap -= COST[i]
	fitted.append(i)
	restore()

func restore() -> void:
	_restyle()
	for i in bits.size(): bits[i].visible = i in fitted
	m.blade = 0 in fitted
	m.low_range = 1 in fitted
	if 4 in fitted and hook not in game.player.interactables: game.player.interactables.append(hook)
	if 3 in fitted: game.roadside.wren_watch = true
	if 2 in fitted: game.crew.meal.visible = not game.director.facts.has("meal")

func _use(id:String) -> void:
	if id=="inspection" and m.camping and not game.book.active and not game.hud.asking():
		game.book.inspection = true
		game.book.open()
		return
	if id!="recovery": return
	if 4 not in fitted:
		game.hud.hint("Build the recovery drum at camp.")
		return
	if m.camping or absf(m.speed)>.3 or game.director.beat not in ["route","pre_chase","wally_done","frostwood","to_end"]:
		game.hud.hint("Park, pack up camp and wait for a quiet stretch.")
		return
	if absf(m.position.x-Route.x_at(m.position.z))<4.:
		game.hud.hint("Already on the road.")
		return
	anchor = Route.point(m.position.z-8.)
	pull = 7.
	game.hud.hint("Recovery line set   /   Stand clear",2.)
	game.sound.cue("ratchet")

func _physics_process(dt:float) -> void:
	_walkaround(dt)
	var lag: Vector3 = m.seat_offset
	vel += (Vector2(lag.x,lag.z)*56.-weight*19.-vel*4.)*dt
	weight = (weight+vel*dt).limit_length(.085)
	cargo.position = Vector3(-.91+weight.x,2.39,6.11+weight.y)
	cargo.rotation.z = -weight.x*.35
	if 3 in fitted: beacon.visible = fmod(game.run.elapsed,1.61)<.28
	if m.camping and not previous and 2 in fitted:
		game.director.facts.erase("meal")
		game.crew.meal.show()
	previous = m.camping
	if pull<=0.: return
	pull -= dt
	var start: Vector3 = m.body.to_global(Vector3(0,1.09,-5.17))
	if absf(m.position.x-Route.x_at(m.position.z))<2.7 or pull<=0. or m.camping or m.speed>.5 or game.player.mode!=game.player.Mode.WORLD or game.director._failing:
		pull = 0.
		cable.hide()
		game.sound.cue("bolt")
		return
	cable.show()
	Cab.span(cable,start,anchor)
	var next: Vector3 = m.position.move_toward(anchor,dt*2.9)
	next.y = Ground.height(next.x,next.z)
	if not game.solids.query(next.x,next.z,1.4).is_empty():
		pull = 0.
		cable.hide()
		game.hud.hint("Recovery path obstructed.")
		return
	m.position = next

const TRIMS := ["Car Deck ochre","Night train teal","Rescue crimson"]
var trims := []
var plates := []
var sockets := []
var flaps := {}
var captured:Node3D
var oscillation := 0.
var last_speed := 0.
var last_thud := 0.

func _outfit() -> void:
	for i in 3:
		var st := Kit.begin()
		var paint:String = ["d8a040","24888c","b1372a"][i]
		for s in [-1.,1.]:
			for j in 6:
				box(st,Vector3(1.365*s,1.87,-2.75+j*1.55),Vector3(.036,.116,1.52),paint)
			for j in 3:
				var at := Vector3(s*1.36,2.31,-2.66+j*.26)
				Kit.beam(st,at,at+Vector3(0,.47,.21),.098,Color(paint))
			for j in 6:
				box(st,Vector3(1.113*s,3.37,-2.34+j*1.38),Vector3(.076,.094,1.32),paint)
			for j in 4:
				box(st,Vector3(s*(.93+.043*j),3.04,-2.27+.018*(j%2)),Vector3(.049,.71,.076),paint if j%2 else "ecd397")
		for j in 12:
			box(st,Vector3(-.94+.171*j,3.46,-4.126),Vector3(.174,.088+.021*(j%2),.076),paint if j%3 else "e5c27b")
		trims.append(Cab.mesh(self,"Interior trim",st))
	for i in 2:
		var s := -1. if i==0 else 1.
		var pos := Vector3(1.49*s,1.52,-1.44)
		var st := Kit.begin()
		box(st,Vector3.ZERO,Vector3(.082,.39,.94),"45312b")
		box(st,Vector3(.053*s,0,0),Vector3(.037,.319,.87),"266367")
		var plate := Cab.mesh(self,"Service",st)
		plate.position = pos
		plates.append(plate)
		Cab.legend(plate,"SERVICE",Vector3(.088*s,0,0),.099,Cab.BONE).rotation.y = s*PI*.5
		sockets.append({"id":"inspection","frame":"rig","modes":["WORLD"],"pos":pos,"prompt":"Inspect Marge and change trim","radius":.59,"reach":2.6})
		st = Kit.begin()
		box(st,Vector3(0,-.25,0),Vector3(.084,.51,.62),"993b2c")
		for j in 3: box(st,Vector3(.051*s,-.14-j*.079,0),Vector3(.04,.045,.48),"452e2b")
		var flap := Cab.mesh(self,"Loose fender",st)
		flap.position = Vector3(1.412*s,1.48,-3.91)
		flaps["lamp%d"%i] = flap
	var steel := Kit.begin()
	Kit.limb(steel,Vector3(.44,.88,-.47),Vector3(.44,.88,-2.21),.118,.083,9,Cab.INK)
	for j in 4:
		var a := Vector3(.44,.88,-1.28-j*.144)
		Kit.limb(steel,a,a+Vector3.FORWARD*.065,.135,.135,9,Color("de743a"))
	box(steel,Vector3(.33,.76,-.81),Vector3(.57,.16,.61),"7f3326")
	captured = Cab.mesh(m.turret.get_node("TurretMesh"),"Captured bolt gun",steel)
	_restyle()

func _restyle() -> void:
	var f = game.director.facts
	for i in 3: trims[i].visible = f.get("trim",0)==i
	captured.visible = f.has("bolt_gun")
	game.gun.paired = captured.visible

func _walkaround(dt:float) -> void:
	oscillation += dt
	for i in 2:
		plates[i].visible = m.camping
		if m.camping and sockets[i] not in game.player.interactables: game.player.interactables.append(sockets[i])
		if not m.camping and sockets[i] in game.player.interactables: game.player.interactables.erase(sockets[i])
	for id in flaps:
		var part = flaps[id]
		part.visible = m.broken.has(id)
		if part.visible:
			part.rotation.x = -.14-clampf(absf(m.speed)*.027,0.,.68)+sin(oscillation*13.)*.093
			part.rotation.z = .28 if id=="lamp1" else -.28
	last_thud -= dt
	var decel := (last_speed-absf(m.speed))/maxf(.001,dt)
	if decel>6.2 and last_speed>4. and last_thud<=0. and game.director.beat!="end":
		last_thud = 1.42
		game.sound.attached(m.body,Vector3(.89,2.22,4.1),"impact_wood_heavy_001",-14.,.74)
		game.sound.attached(m.body,Vector3(-1.,1.,-3.),"air",-18.,.89)
		vel.y -= .43
	last_speed = absf(m.speed)
