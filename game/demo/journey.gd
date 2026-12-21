extends Node
## The road economy belongs to one run. Nothing here survives a restart.
const Kit := preload("res://game/world/mesh_kit.gd")
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const Seam := preload("res://game/world/seam.gd")
const IRON := Color("332e33")
const AMBER := Color("f5a543")
var game
var distance := 0.
var recovered := 0
var scrap := 0
var upgrades: Array[String] = []
var rack := Node3D.new()
var bars := Node3D.new()
var lamp_bulbs: MeshInstance3D
var dial := Node3D.new()
var storm := 0.
var elapsed := 0.
var stop_z := 0.
var cache := Node3D.new()
var announced := false
var taken := false
var beacon_lit := false
var scar_count := 0
var last_hp := 100.
var wren_tuned := false
var relay_taken := false
var choosing := false


func mesh(parent: Node3D, st: SurfaceTool, lit := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Kit.finish(st,Kit.glow() if lit else null)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func box(st: SurfaceTool, at: Vector3, size: Vector3, c: Color) -> void:
	Kit.box(st,Transform3D(Basis(),at),size,c)


func setup(scene) -> void:
	game = scene
	var m = scene.marge
	m.body.add_child(rack)
	m.body.add_child(bars)
	rack.hide()
	bars.hide()
	var st := Kit.begin()
	var glow := Kit.begin()
	for s in [-1.,1.]:
		Kit.beam(st,Vector3(s*.98,4.08,-4.2),Vector3(s*.98,4.44,-4.2),.087,IRON)
	box(st,Vector3(0,4.41,-4.18),Vector3(2.34,.11,.17),IRON)
	for i in 6:
		var center := Vector3((i-2.5)*.345,4.59,-4.19)
		var face := Basis(Vector3.RIGHT,-PI/2)
		Kit.cylinder(st,Transform3D(face,center),.153,.153,.17,12,IRON)
		Kit.cylinder(glow,Transform3D(face,center+Vector3.FORWARD*.171),.12,.12,.01,12,Color("fff1af"))
	mesh(rack,st)
	lamp_bulbs = mesh(rack,glow,true)
	st = Kit.begin()
	for s in [-1.,1.]:
		for i in 5:
			var at := Vector3(s*1.373,1.19,-3.72+i*2.04)
			box(st,at,Vector3(.16,.52,1.96),IRON)
			box(st,at+Vector3(s*.09,0,0),Vector3(.046,.39,1.79),Color("866046"))
			for z in [-.74,.74]:
				box(st,at+Vector3(s*.116,0,z),Vector3(.036,.44,.055),AMBER)
		Kit.beam(st,Vector3(s*1.37,1.42,-4.54),Vector3(s*.92,1.62,-5.65),.12,IRON)
	for h in [1.25,1.62]:
		box(st,Vector3(0,h,-5.66),Vector3(2.15,.116,.13),IRON)
	mesh(bars,st)
	# A moving radio needle in the player's sightline.
	m.body.add_child(dial)
	dial.position = Vector3(.43,2.325,-4.23)
	st = Kit.begin()
	box(st,Vector3(0,.06,0),Vector3(.35,.158,.075),IRON)
	box(st,Vector3(0,.069,.042),Vector3(.306,.104,.012),Color("e7bd76"))
	for i in 17:
		box(st,Vector3((i-8)*.016,.103,.05),Vector3(.004,.023 if i%4 else .038,.005),IRON)
	mesh(dial,st)
	st = Kit.begin()
	Kit.beam(st,Vector3.ZERO,Vector3.UP*.119,.009,Color("cf3125"))
	var needle := mesh(dial,st,true)
	needle.position = Vector3(0,.004,.06)
	needle.name = "Needle"
	m.hull_changed.connect(_scar)
	scene.pickers.wrecked.connect(_salvage)
	scene.player.interacted.connect(_interact)
	_roadside()


func _roadside() -> void:
	# A stranded survey sled can turn up at either of two clearings.
	stop_z = Seam.boundary()-float([185.,315.].pick_random())
	var pos := Route.point(stop_z)+Route.right(stop_z)*8.8
	pos.y = Ground.height(pos.x,pos.z)
	cache.position = pos
	cache.rotation.y = atan2(-Route.forward(stop_z).x,-Route.forward(stop_z).z)
	game.add_child(cache)
	var st := Kit.begin()
	for x in [-.57,.57]:
		Kit.beam(st,Vector3(x,.04,-1.4),Vector3(x,.04,1.6),.13,IRON)
		Kit.beam(st,Vector3(x,.04,1.6),Vector3(x,.44,1.95),.13,IRON)
	box(st,Vector3(0,.47,0),Vector3(1.58,.75,2.6),Color("913e2b"))
	box(st,Vector3(0,.88,0),Vector3(1.64,.16,2.7),Color("d2e5ea"))
	for z in [-.87,.87]:
		box(st,Vector3(0,.52,z),Vector3(1.64,.84,.094),IRON)
	Kit.beam(st,Vector3(.59,.69,-.7),Vector3(.59,3.7,-.7),.055,IRON)
	box(st,Vector3(.94,3.34,-.7),Vector3(.67,.49,.055),AMBER)
	mesh(cache,st)
	st = Kit.begin()
	box(st,Vector3(-.8,.49,0),Vector3(.03,.4,.13),Color.WHITE)
	box(st,Vector3(-.8,.49,0),Vector3(.03,.13,.4),Color.WHITE)
	box(st,Vector3(.59,3.75,-.7),Vector3(.18,.23,.18),AMBER)
	mesh(cache,st,true)
	game.player.interactables.append({"id":"sled","frame":"world","pos":cache.to_global(Vector3(-.64,.72,0)),"radius":.75,"reach":3.3,"modes":["WORLD"],"prompt":"Inspect the stranded survey sled"})


func _interact(id: String) -> void:
	if id=="supply" and not relay_taken:
		relay_taken = true
		recovered += 3
		scrap += 3
		game.marge.fuel = minf(100.,game.marge.fuel+18.)
	if id!="sled" or taken or game.hud.asking(): return
	choosing = true
	game.player.frozen = true
	var options: Array[String] = ["Take the fuel and two scrap","Spend 15 battery on a rescue beacon","Walk away"]
	game.hud.ask(options)
	var choice = await game.hud.chosen
	choosing = false
	if game.director.beat=="end" or game.director._failing: return
	game.player.frozen = false
	if choice==2: return
	taken = true
	if choice==0:
		recovered += 2
		scrap += 2
		game.marge.fuel = minf(100.,game.marge.fuel+35.)
		cache.get_child(1).hide()
		game.hud.hint("Survey fuel recovered    +2 scrap")
	else:
		if game.marge.charge<15.:
			game.hud.hint("Need 15 battery. Drive with lights off to recharge.")
			return
		game.marge.charge = maxf(0.,game.marge.charge-15.)
		beacon_lit = true
		game.director.facts["beacon"] = true
		game.hud.hint("Rescue Six picked up the beacon. A crew is on its way.",5.)
	game.player.interactables = game.player.interactables.filter(func(item): return item.id!="sled")


func _scar(hp: float) -> void:
	if hp<last_hp and scar_count<14:
		var s := -1. if scar_count%2 else 1.
		var st := Kit.begin()
		var at := Vector3(s*1.31,1.66+.14*(scar_count%3),-3.6+fmod(scar_count*3.76,9.1))
		for i in 3:
			var start := at+Vector3(0,.034*i,0)
			Kit.limb(st,start,start+Vector3(0,.093,.18+i*.119),.023,.003,5,IRON if i!=1 else Color("cda879"))
		mesh(game.marge.body,st)
		scar_count += 1
	last_hp = hp


func _salvage(_left: int) -> void:
	if not game.pickers.player_wreck: return
	recovered += 1
	scrap += 1
	if recovered==3: game.hud.hint("3 scrap recovered   /   Fit armour or lamps at the workbench",5.)


const MODS := ["winch","coil","twin","anchor"]
const DESCRIPTIONS := {
	"winch":"Winch   /   Reel in a hit buggy",
	"coil":"Electric coil   /   Stall hooked engines",
	"twin":"Twin hooks   /   Link two successive targets",
	"anchor":"Heavy anchor   /   Strip armour on the first hit"
}

func fit(id: String) -> bool:
	if id in upgrades or scrap<3: return false
	if id in MODS:
		if MODS.find(id)!=game.pickers.weapon_mods.size(): return false
		game.pickers.weapon_mods.append(id)
	elif id not in ["armour","lamps"]: return false
	scrap -= 3
	upgrades.append(id)
	if id=="armour":
		bars.show()
		game.marge.armoured = true
	elif id=="lamps":
		rack.show()
		game.marge.floods = true
	game.sound.cue("bolt")
	return true


func workshop() -> void:
	if scrap<3 or upgrades.size()==6:
		game.hud.hint("All upgrades fitted." if upgrades.size()==6 else "Need 3 scrap. Salvage Picker wrecks or visit Relay Six.")
		return
	if game.hud.asking() or game.director._failing: return
	var ids: Array[String] = []
	var options: Array[String] = []
	for id in ["armour","lamps"]:
		if id in upgrades: continue
		ids.append(id)
		options.append("3 scrap   /   Side armour, 30% less damage" if id=="armour" else "3 scrap   /   Roof lights, wider Stilt protection")
	var level: int = game.pickers.weapon_mods.size()
	if level<MODS.size(): options.append("Harpoon   /   "+MODS[level].capitalize()+" or save scrap")
	else: options.append("Save the scrap")
	choosing = true
	game.player.frozen = true
	game.hud.ask(options)
	var pick = await game.hud.chosen
	if pick==ids.size() and level<MODS.size() and not game.director._failing and game.director.beat!="end":
		var mod: String = MODS[level]
		ids = [mod]
		var offer: Array[String] = ["3 scrap   /   "+DESCRIPTIONS[mod],"Save the scrap"]
		game.hud.ask(offer)
		pick = await game.hud.chosen
	choosing = false
	if game.director.beat=="end" or game.director._failing: return
	game.player.frozen = false
	if pick<ids.size() and fit(ids[pick]): game.hud.hint("Fitted   /   "+ids[pick].capitalize())


func _physics_process(dt: float) -> void:
	var m = game.marge
	var d = game.director
	if d.beat in ["intro","end"] or d._failing:
		if choosing and game.hud.asking(): game.hud._pick(game.hud._choice_count-1)
		return
	var metres := absf(m.speed)*dt
	distance += metres
	var rate_per_metre := .0086 if m.position.z>700. else .016
	m.fuel = maxf(0.,m.fuel-metres*rate_per_metre*(.78+.22*m.power))
	var rate := .82 if absf(m.speed)>4 else .05
	if d.facts.has("aside3") and m.lights_on: rate += .21
	if m.lights_on: rate -= 1.25 if not m.floods else 1.76
	if d.facts.wren=="stay" and (not game.roadside.wren_watch or 3 in game.yard.fitted) and m.lights_on: rate += .41
	m.charge = clampf(m.charge+dt*rate,0.,100.)
	if d.facts.wren=="stay" and not wren_tuned:
		wren_tuned = true
		m.charge = minf(100.,m.charge+18.)
	if m.floods:
		lamp_bulbs.visible = m.powered_floods()
		for lamp in m.headlights:
			lamp.spot_range = 85. if m.powered_floods() else 55.
			lamp.spot_angle = 39. if m.powered_floods() else 28.
	var gap: float = m.position.z-stop_z
	if gap>0. and gap<81. and not announced and not d._flags.has("talking"):
		announced = true
		game.hud.hint("Survey sled on the right   /   Stop and walk out to inspect",5.)


func _process(dt: float) -> void:
	elapsed += dt
	if beacon_lit: cache.get_child(1).visible = fmod(elapsed,1.2)<.8
	var m = game.marge
	var z: float = m.position.z
	var sand := smoothstep(0.,99.,-z-292.)*(1.-smoothstep(0.,117.,-z-422.))
	var snow := smoothstep(0.,86.,Seam.boundary()-z-145.)*(1.-smoothstep(0.,89.,Seam.boundary()-z-337.))
	storm = clampf((sand+snow)*(.74+.23*sin(elapsed*1.74)+.08*sin(elapsed*3.6)),0.,1.)
	var post: ShaderMaterial = game.post.mesh.material
	post.set_shader_parameter("squall_power",storm)
	var signal_level: float = 1. if game.hud.current_who in ["JUNE","TRANSMISSION","BULL","SNARE","KITE","ROOK"] else .08
	dial.get_node("Needle").rotation.z = -.92+signal_level*(1.08+.43*sin(elapsed*19.)+.22*sin(elapsed*8.))
	game.hud.stores.text = "FUEL %d  /  BAT %d  /  %d SCRAP" % [ceil(m.fuel),ceil(m.charge),scrap]
