extends Node
## Optional, per-journey crew interactions. Captions use the normal skip and replay controls.
var game
var facts: Dictionary
var mugs: Node3D
var meal: Node3D
var badges: Array[Node3D] = []
var pet_time := 0.
var chat := 0
var last_chat := -1
var radio_index := 0
var last_ping := 0.
var scan_wait := 0.
const Kit := preload("res://game/world/mesh_kit.gd")
const CHAT := [
	["I used to sleep through the engine. Then June fixed the rattle. Didn't sleep for a week.", "You hear that little tick? I put it back."],
	["Biscuit saved my life once. Bit through a live wire.", "Mind you, he was the one who started the fire."],
	["If we ever find a lake, I'm taking a whole day off.", "You can wash the truck. I'll be in the water."],
]


func _target(id: String, pos: Vector3, prompt: String, reach := 1.9) -> void:
	game.player.interactables.append({"id":id,"frame":"rig","pos":pos,"radius":.5,"prompt":prompt,"reach":reach,"modes":["RIG"]})


func _mesh(st: SurfaceTool, parent: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = Kit.finish(st)
	parent.add_child(n)
	return n


func setup(scene: Node) -> void:
	game = scene
	facts = game.director.facts
	var cabin: Node3D = game.marge.body
	_target("coffee",Vector3(-.93,2.51,1.),"Brew coffee for the crew")
	_target("share",Vector3(-.94,2.43,2.24),"Share a meal")
	_target("pet",Vector3(-.72,1.95,3.65),"Pet Biscuit",2.16)
	_target("chat",Vector3(.62,2.64,-2.64),"Talk to Dot",2.3)
	_target("scan",Vector3(.77,2.63,5.27),"Scan the shortwave")
	_target("patch",Vector3(-.69,1.73,5.38),"Patch the hull",2.17)
	game.player.interactables.append({"id":"supply","frame":"world","pos":game.spur.camp.to_global(Vector3(0,1.43,.39)),"radius":.8,"prompt":"Salvage the relay kit","reach":2.3,"modes":["WORLD"]})
	var st := Kit.begin()
	for i in 2:
		var base := Vector3(-.76,2.36,1.41+i*.19)
		Kit.limb(st,base,base+Vector3.UP*.128,.061,.068,14,Color("ffefc1") if i==0 else Color("268782"))
		Kit.limb(st,base+Vector3.UP*.128,base+Vector3.UP*.131,.06,.06,14,Color("42271c"))
		for y in [.032,.105]:
			Kit.beam(st,base+Vector3(.05,y,0),base+Vector3(.103,y,0),.013,Color("d4c295"))
		Kit.beam(st,base+Vector3(.103,.032,0),base+Vector3(.103,.105,0),.013,Color("d4c295"))
	mugs = _mesh(st,cabin)
	mugs.hide()
	st = Kit.begin()
	Kit.limb(st,Vector3(-.89,2.356,2.22),Vector3(-.89,2.39,2.22),.144,.179,16,Color("ebd3a2"))
	for i in 4:
		Kit.box(st,Transform3D(Basis(Vector3.UP,i*.15),Vector3(-.91,2.409+i*.031,2.22)),Vector3(.18,.028,.113),Color("dea354"))
	meal = _mesh(st,cabin)
	# Salvaged shortwave and a row of souvenir mounts above the port bench.
	st = Kit.begin()
	Kit.box(st,Transform3D(Basis(),Vector3(.99,2.57,5.27)),Vector3(.38,.33,.57),Color("453739"))
	Kit.box(st,Transform3D(Basis(),Vector3(.79,2.61,5.28)),Vector3(.03,.085,.43),Color("eca94b"))
	for i in 3:
		Kit.limb(st,Vector3(.79,2.48,5.11+i*.16),Vector3(.731,2.48,5.11+i*.16),.043,.043,9,Color("222225"))
	Kit.box(st,Transform3D(Basis(),Vector3(-.94,3.533,5.76)),Vector3(.142,.246,1.48),Color("553e32"))
	_mesh(st,cabin)
	for i in 3:
		st = Kit.begin()
		var p := Vector3(-.856,3.54,5.3+i*.46)
		Kit.limb(st,p,p+Vector3.RIGHT*.023,.109,.109,8,Color("d39d42"))
		Kit.limb(st,p+Vector3.RIGHT*.024,p+Vector3.RIGHT*.036,.084,.084,8,[Color("237774"),Color("9d372b"),Color("547fac")][i])
		var badge := _mesh(st,cabin)
		badge.hide()
		badges.append(badge)
		var tag := Label3D.new()
		tag.text = ["FM","09","✳"][i]
		tag.position = p+Vector3.RIGHT*.039
		tag.rotation.y = PI*.5
		tag.font_size = 64
		tag.pixel_size = .00132
		tag.render_priority = 12
		badge.add_child(tag)
	for i in 2:
		var socket := Marker3D.new()
		socket.name = "CrewSeat%d" % (i+1)
		socket.position = Vector3(-.89,1.95,5.34+.86*i)
		socket.rotation.y = -PI*.5
		cabin.add_child(socket)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0,3.72,5.67)
	lamp.omni_range = 2.62
	lamp.light_color = Color("ffc68a")
	lamp.light_energy = .87
	cabin.add_child(lamp)
	game.player.interacted.connect(_interact)


func _process(dt: float) -> void:
	scan_wait = maxf(0.,scan_wait-dt)
	last_ping = maxf(0.,last_ping-dt)
	if pet_time > 0.:
		pet_time = maxf(0.,pet_time-dt)
		game.biscuit.rotation.z = .145*sin(pet_time*10.)*minf(1.,pet_time*4.)
		game.biscuit.rotation.x = -.17*sin(pet_time*PI/2.)
	badges[0].visible = facts.has("relay_kit")
	badges[1].visible = facts.has("dispatch")
	badges[2].visible = facts.get("struck",0)>0 or game.director.beat=="to_end"


func _interact(id: String) -> void:
	var hud = game.hud
	match id:
		"supply":
			if facts.has("relay_kit"):
				hud.hint("Only the empty cases are left.")
				return
			facts["relay_kit"] = "taken"
			for item in game.player.interactables:
				if item.id == "supply": item.prompt = "Inspect empty cases"
			game.sound.cue("relay")
			hud.hint("Relay 6   ·   Spare plating, FM badge and a patrol recording. Scan it in the rear bay.",7.)
		"patch":
			var truck = game.marge
			if truck.hull >= 100.:
				hud.hint("Hull intact. The patches can wait.")
				return
			var patches := 1+int(facts.has("relay_kit"))
			if facts.get("patches",0)>=patches:
				hud.hint("No spare plates left.")
				return
			facts["patches"] = facts.get("patches",0)+1
			truck.hull = minf(100.,truck.hull+25.)
			truck.hull_changed.emit(truck.hull)
			game.sound.cue("bolt")
			hud.hint("Plate fitted   ·   Hull %d%%" % int(truck.hull))
		"pet":
			if pet_time > 0.: return
			pet_time = 2.
			facts["biscuit"] = "petted"
			game.sound.cue("step")
			hud.hint("Biscuit leans into your hand.",2.4)
		"coffee":
			if mugs.visible:
				hud.hint("The coffee is still hot.")
				return
			mugs.show()
			facts["coffee"] = "brewed"
			game.sound.cue("air")
			hud.caption("DOT","That smells like June's coffee. Leave mine on the stove.")
		"share":
			if not meal.visible:
				hud.hint("The plate is empty.")
				return
			meal.hide()
			facts["meal"] = "shared"
			hud.caption("WREN" if hud.wren_known else "DOT","Here. Half for you. And save the crust for Biscuit.")
		"chat":
			if last_ping > 0.: return
			last_ping = 6.
			if facts.has("dispatch") and not facts.has("warning_told"):
				facts["warning_told"] = true
				hud.caption("DOT","That patrol notice said bring her in alive. They didn't say what happens after.")
			elif game.director.beat == "chase":
				hud.caption("DOT","Save the questions. I need you on that gun.")
			else:
				chat = (last_chat+randi_range(1,CHAT.size()-1))%CHAT.size()
				last_chat = chat
				for line in CHAT[chat]: hud.caption("DOT",line)
		"scan":
			if scan_wait > 0.: return
			scan_wait = 5.
			game.sound.cue("static")
			var messages := ["Relay Six to all posts. No beds left. Leave the porch light on for stragglers.", "Anyone north of the pink, keep your lamps on. They move when it goes dark."]
			if facts.has("relay_kit") or facts.has("dispatch"):
				messages.push_front("Patrol Nine. Find the girl in the yellow coat. Collect her radio. No witnesses.")
				if not facts.has("intercept"):
					radio_index = 0
					facts["intercept"] = true
			var line: String = messages[radio_index%messages.size()]
			radio_index += 1
			hud.caption("TRANSMISSION",line)
