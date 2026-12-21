extends Node3D
const Kit := preload("res://game/world/mesh_kit.gd")
const Cab := preload("res://game/vehicle/cockpit.gd")
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const Threats := preload("res://game/world/threats.gd")
const STOPS := [
	[3320.,1.,"LARK FUEL","Check the pump log","The gauge sticks at empty. One last can under the till.   /   Sal"],
	[1810.,-1.,"SHELTER 8","Read the hatch","Two kids below. Vent fan needs power. Please leave the cell in."],
	[1082.,1.,"NINE AM","Answer the relay","A spotter offers one clean shot at a tow crew in exchange for fuel."]]
var game
var m
var found := {}
var warned := {}
var smoke := 0
var mines := 0
var keys := [KEY_G,KEY_X,KEY_Q]
var markers: Array[float] = []
var charges: Array[Node3D] = []
var lettering := "MARGE"
var plates: Array[Label3D] = []
var hood := Node3D.new()
var shade: MeshInstance3D
var sighting := 0.
var last_raid := -1.
var checking := false
var knocked := false
var latch := {"id":"bonnet","frame":"rig","pos":Vector3(0,1.84,-4.99),"radius":.77,"reach":2.6,"prompt":"Service Marge   /   June’s log","modes":["WORLD"]}

func setup(scene) -> void:
	game = scene
	m = game.marge
	for i in STOPS.size(): _site(i)
	game.player.interacted.connect(_use)
	game.player.interactables.append(latch)
	for sign_x in [-1.,1.]:
		var plate := Cab.legend(m.body,lettering,Vector3(1.352*sign_x,2.092,1.38),.079,Color("ffe5a7"))
		plate.rotation.y = sign_x*PI*.5
		plates.append(plate)
	m.body.add_child(hood)
	hood.position = Vector3(0,2.21,-4.87)
	var panel := Kit.begin()
	_box(panel,Vector3(0,-.38,0),Vector3(1.21,.76,.065),"803d31")
	for i in 6: _box(panel,Vector3(0,-.15-.085*i,-.044),Vector3(1.04,.046,.039),"332d26")
	_box(panel,Vector3(0,-.68,-.052),Vector3(.22,.04,.055),"dfb767")
	Cab.mesh(hood,"Service hatch",panel)
	var memo := Kit.begin()
	_box(memo,Vector3(.24,-.44,.035),Vector3(.38,.28,.012),"eed39a")
	for i in 5: _box(memo,Vector3(.24,-.36-i*.04,.043),Vector3(.23+.034*sin(i*3.),.012,.003),"5f4034")
	_box(memo,Vector3(.29,-.30,.047),Vector3(.13,.055,.008),"bd9264")
	Cab.mesh(hood,"June log",memo)
	var fins := Kit.begin()
	_box(fins,Vector3(0,1.82,-4.812),Vector3(1.19,.74,.045),"24201f")
	for i in 12: _box(fins,Vector3(-.53+i*.05,1.82,-4.847),Vector3(.023,.62,.027),"9d855b")
	_box(fins,Vector3(.33,1.76,-4.845),Vector3(.41,.31,.03),"495959")
	for i in 2: _box(fins,Vector3(.21+i*.24,1.96,-4.845),Vector3(.075,.09,.04),"ce5331" if i else "ada697")
	Cab.mesh(m.body,"Cooling fins and cell",fins)
	var st := Kit.begin()
	for side in [-1,1]:
		Kit.beam(st,Vector3(side*.18,3.9,0),Vector3(side*.65,0,.2),.098,Color("080e11"))
		Kit.beam(st,Vector3(side*.2,4.1,0),Vector3(side*.9,1.34,-.5),.073,Color("080e11"))
	Kit.limb(st,Vector3(0,3.1,0),Vector3(0,4.6,0),.13,.42,7,Color("081216"))
	_box(st,Vector3(0,4.96,-.22),Vector3(.33,.82,.42),"081216")
	shade = Cab.mesh(self,"In the silver",st,true)
	shade.layers = 16
	shade.hide()
	game.camera.set_cull_mask_value(5,false)
	game.rear.set_cull_mask_value(5,true)

func stencil(words: String) -> void:
	lettering = words.strip_edges().to_upper().left(16)
	if lettering.is_empty(): lettering = "MARGE"
	for plate in plates: plate.text = lettering

func _box(st: SurfaceTool,p: Vector3,size: Vector3,hex: String) -> void:
	Kit.box(st,Transform3D(Basis(),p),size,Color(hex))

func _site(i: int) -> void:
	var row: Array = STOPS[i]
	var z: float = row[0]
	var side: float = row[1]
	var p: Vector3 = Route.point(z)+Route.right(z)*side*9.
	for k in 30:
		if game.solids.query(p.x,p.z,1.6).is_empty(): break
		z -= 3.
		p = Route.point(z)+Route.right(z)*side*9.
	p.y = Ground.height(p.x,p.z)
	var root := Node3D.new()
	add_child(root)
	markers.append(p.z)
	root.position = p
	root.rotation.y = atan2(-Route.forward(z).x,-Route.forward(z).z)-side*.82
	var st := Kit.begin()
	var ink: String = ["a94227","24645d","344958"][i]
	for s in [-1,1]:
		_box(st,Vector3(s*1.12,1.21,-.44),Vector3(.1,4.5,.12),"443329")
	_box(st,Vector3(0,3.08,-.42),Vector3(2.92,.78,.15),ink)
	_box(st,Vector3(0,2.73,-.32),Vector3(2.93,.067,.05),"edb049")
	Cab.legend(root,row[2],Vector3(0,3.1,-.327),.236,Color("ffe6aa"))
	if i==0:
		_box(st,Vector3(0,2.54,-.38),Vector3(4.2,.18,2.61),"c36c39")
		_box(st,Vector3(0,.45,0),Vector3(.81,1.88,.61),ink)
		_box(st,Vector3(0,1.52,0),Vector3(.99,.68,.72),"ddbd81")
		_box(st,Vector3(0,1.53,.37),Vector3(.74,.36,.05),"282823")
		Cab.legend(root,"00.0",Vector3(0,1.53,.41),.13,Color("f7dca1"))
		for j in 12:
			Kit.beam(st,Vector3(.46+.29*sin(PI*j/12),1.56-.1*j,0),Vector3(.46+.29*sin(PI*(j+1)/12),1.46-.1*j,0),.049,Color("282321"))
	elif i==1:
		_box(st,Vector3(0,-.12,0),Vector3(2.29,1.5,1.52),"987359")
		_box(st,Vector3(0,.68,0),Vector3(1.76,.12,1.3),ink)
		_box(st,Vector3(0,.76,.43),Vector3(.55,.12,.08),"e3ae45")
		for side_x in [-1,1]:
			_box(st,Vector3(side_x*.96,.75,.36),Vector3(.06,.78,.06),"ecae43")
			_box(st,Vector3(side_x*.96,1.12,0),Vector3(.06,.06,.81),"ecae43")
			_box(st,Vector3(side_x*.96,.75,-.36),Vector3(.06,.78,.06),"ecae43")
		_box(st,Vector3(.85,.71,-.5),Vector3(.26,1.38,.27),"46413c")
		for j in 5: _box(st,Vector3(.85,1.+.14*j,-.5),Vector3(.39,.074,.5),"363b34")
	else:
		_box(st,Vector3(0,.46,0),Vector3(1.4,1.98,.79),ink)
		for j in 7: _box(st,Vector3(-.3,1.32-j*.071,.41),Vector3(.54,.041,.06),"1c1c22")
		for j in 4: _box(st,Vector3(.32,.87+j*.137,.41),Vector3(.16,.08,.08),"efa534")
		for j in 6: _box(st,Vector3(0,3.8+j*.48,-.52),Vector3(1.76-.24*j,.057,.08),"ba754a")
		_box(st,Vector3(0,3.66,-.52),Vector3(.066,5.44,.08),"553928")
	Cab.mesh(root,"Outpost",st)
	game.solids.add(Vector3(p.x,p.z,.95 if i==1 else .69))
	game.player.interactables.append({"id":"mile%d"%i,"frame":"world","pos":p+Vector3.UP*(.76 if i==1 else 1.3),"prompt":row[3],"modes":["WORLD"],"radius":1.1,"reach":3.1})

func _use(id: String) -> void:
	if checking or game.hud.asking() or (id!="bonnet" and not id.begins_with("mile")): return
	if absf(m.speed)>.5: return
	var options: Array[String] = []
	var i := -1
	if id=="bonnet":
		create_tween().tween_property(hood,"rotation:x",1.53,.42)
		game.sound.cue("bolt")
		options.assign(["June’s log   /   Swap battery   ·   1 scrap","Flush radiator   /   restore 20 hull   ·   2 scrap","Close the hatch"])
		game.hud.hint("JUNE   /   If she ticks after you kill the motor, let her cool. Burns take weeks.",10.)
	else:
		i = int(id.trim_prefix("mile"))
		if found.has(id):
			game.hud.hint(found[id],5.)
			return
		game.hud.hint(STOPS[i][4],12.)
		options.assign([["Take fuel and 2 scrap","Leave the fuel, take 3 scrap"],["Power the fan   /   12 battery","Strip fan   /   3 scrap"],["Hire spotter   /   8 fuel","Salvage the radio   /   2 scrap"]][i])
		options.append("Walk away")
	checking = true
	game.player.frozen = true
	game.hud.ask(options)
	var pick: int = await game.hud.chosen
	checking = false
	game.player.frozen = false
	if i==-1: create_tween().tween_property(hood,"rotation:x",0.,.38)
	if pick not in [0,1]: return
	var scrap := 0
	var note := ""
	match i:
		-1:
			if game.run.scrap<pick+1 or (m.charge>=100. if pick==0 else m.hull>=100. and game.engine_life.leak==0. and game.engine_life.heat<.63):
				game.hud.hint("Need more scrap." if game.run.scrap<pick+1 else "Already at full capacity.")
				return
			game.run.scrap -= pick+1
			if pick==0: m.charge = 100.
			else:
				game.engine_life.flush()
				m.hull = minf(100.,m.hull+20.)
				m.hull_changed.emit(m.hull)
			game.sound.cue("bolt")
			game.hud.hint("Fresh battery" if pick==0 else "Radiator flushed")
			return
		0:
			scrap = 2+pick
			if pick==0: m.fuel = minf(100.,m.fuel+19.)
			note = "Fuel recovered" if pick==0 else "Can left for the next driver"
		1:
			if pick==0 and m.charge<12.:
				game.hud.hint("Need 12 battery")
				return
			if pick==0: m.charge -= 12.
			else: scrap = 3
			game.director.facts.fan = pick==0
			note = "Fan running. Two taps from below." if pick==0 else "Vent stripped. The tapping stopped."
		2:
			if pick==0 and m.fuel<8.:
				game.hud.hint("Need 8 fuel")
				return
			if pick==0:
				m.fuel -= 8.
				game.director.facts.spotter = true
			else: scrap = 2
			note = "Nine AM listening for tow crews" if pick==0 else "Radio dismantled"
	game.run.scrap += scrap
	game.run.recovered += scrap
	found[id] = note
	game.sound.cue("bolt")
	game.hud.hint(note+("   /   +%d scrap     [I] Craft"%scrap if scrap else ""),5.)

func _unhandled_input(event: InputEvent) -> void:
	var action := -1
	if event is InputEventKey and event.pressed and not event.echo: action = keys.find(event.physical_keycode)
	if event is InputEventJoypadButton and event.pressed:
		action = [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_B].find(event.button_index)
	if action<0: return
	if game.director.beat!="chase" or game.player.frozen or game.hud.asking(): return
	var pack = game.pickers
	var raid = pack.raid
	match action:
		0:
			if smoke<=0 or pack.disarray>0.:
				game.hud.hint("Smoke active or empty   /   [I] Field kit")
				return
			smoke -= 1
			pack.disarray = 5.
			var puff := Threats.make_puffs(Threats.SMOKE,3.,3.5,2.3,58)
			m.body.add_child(puff)
			puff.position = Vector3(0,1.2,7.)
			puff.local_coords = false
			get_tree().create_timer(4.,false).timeout.connect(func(): puff.emitting = false)
			get_tree().create_timer(7.,false).timeout.connect(puff.queue_free)
			game.sound.cue("static")
			game.hud.hint("Smoke out   /   five seconds before they regroup")
		1:
			if mines<=0:
				game.hud.hint("No mines   /   [I] Field kit")
				return
			mines -= 1
			var st := Kit.begin()
			Kit.limb(st,Vector3.ZERO,Vector3.UP*.19,.49,.35,10,Color("d87522"))
			_box(st,Vector3.UP*.21,Vector3(.36,.06,.36),"ffdb63")
			var mine := Cab.mesh(self,"Axle mine",st)
			mine.position = m.body.to_global(Vector3(0,0,9.7))
			mine.position.y = Ground.height(mine.position.x,mine.position.z)
			charges.append(mine)
			game.sound.cue("bolt")
			game.hud.hint("Mine set   /   draw them across your tracks",2.)
		2:
			if raid.source.is_empty() or not raid.boarding or raid.elapsed<2.95: return
			if game.player.mode!=game.player.Mode.RIG or (raid.elapsed<5.52 and m.body.to_local(game.camera.global_position).y<4.3) or game.camera.global_position.distance_to(raid.rider.global_position)>3.4: return
			raid.source.limp = 4.
			raid.release_line(m)
			game.player.shake(.16)
			game.sound.cue("bolt")
			game.hud.hint("Boarder thrown clear",2.)
		_: return
	get_viewport().set_input_as_handled()

func _physics_process(dt: float) -> void:
	var d = game.director
	if d.beat=="chase":
		var raid = game.pickers.raid
		if not raid.source.is_empty():
			if d.facts.get("spotter",false) and raid.elapsed>.67:
				d.facts.spotter = false
				raid.source.limp = 4.
				raid.release_line(m)
				game.sound.cue("bolt")
				game.hud.hint("NINE AM   /   One clean shot. Cable down.",3.)
			elif raid.boarding and raid.elapsed>=6.19 and game.roadside.assignment=="watch" and m.driver!="dot":
				raid.source.limp = 4.
				raid.release_line(m)
				game.sound.attached(m.body,Vector3(0,2.,0),"bolt",-3.,.79)
				game.hud.hint("Dot caught the boarder at the hatch",2.)
			elif raid.boarding and raid.elapsed>=5.52 and last_raid<5.52:
				game.sound.attached(m.body,Vector3(0,3.,0),"ratchet",-4.,.73)
				game.hud.hint("Inside Marge!   /   [%s] Shove close or shoot the cable"%("B" if game.hud.pad else OS.get_keycode_string(keys[2])),2.)
			elif raid.boarding and raid.elapsed>=2.95 and last_raid<2.95:
				game.hud.hint("Boarder on the roof   /   [%s] Shove up close or shoot the line"%("B" if game.hud.pad else OS.get_keycode_string(keys[2])),2.5)
		last_raid = raid.elapsed if not raid.source.is_empty() else -1.
	for mine in charges.duplicate():
		var spent: bool = d.beat!="chase" or mine.position.distance_to(m.position)>125.
		if not spent:
			for b in game.pickers.buggies:
				if b.state in ["chase","ram","brake"] and b.pos.distance_to(mine.position)<2.7:
					b.overturn = true
					b.blast = mine.position
					game.impacts.soil.dig(mine.position,2.65,.61)
					game.impacts.dent_car(b.node,mine.position,21.)
					game.pickers._wreck(b)
					game.sound.world_cue("impact_metal_heavy_003",mine.position,-3.,.58)
					spent = true
					break
		if spent:
			charges.erase(mine)
			mine.queue_free()
	if m.camping and game.roadside.camp_time>5. and not knocked and not game.hud.talking() and not game.hud.asking():
		if d.facts.has("fan") and not d.facts.has("remembered"):
			d.facts.remembered = true
			game.hud.caption("DOT","Two taps. They heard us." if d.facts.fan else "I could still hear them tapping when we pulled out.")
		if game.night.night>.38:
			knocked = true
			for t in [.1,.53,1.6]:
				get_tree().create_timer(t,false).timeout.connect(func():
					if m.camping: game.sound.attached(m.body,Vector3(-1.33,2.3,1.),"impact_metal_light_002",-6.,.68))
			game.hud.hint("Biscuit won’t go outside.",4.)
	if not m.camping: knocked = false
	if d.beat in ["route","pre_chase"] and not game.player.frozen:
		for i in STOPS.size():
			var gap: float = m.position.z-markers[i]
			if gap>42. and gap<129. and not warned.has(i) and not game.hud.talking():
				warned[i] = true
				game.hud.hint("%s   /   %s shoulder   ·   Brake to explore   [I] Field kit"%[STOPS[i][2],"Right" if STOPS[i][1]>0 else "Left"],4.)
	shade.hide()
	if d.beat in ["frostwood","to_end"] and game.night.encounter_active() and d.stilt_stage=="done" and not game.hud.talking() and sighting<2.5:
		if not warned.has("mirror") and not game.hud.talking():
			warned.mirror = true
			game.hud.hint("Something is matching your pace.   [M] Mirror",5.)
		if game.glass.visible:
			sighting += dt
			shade.visible = sighting<2.5
			shade.position = m.body.to_global(Vector3(2.,0,31.-sighting*4.))
			shade.position.y = Ground.height(shade.position.x,shade.position.z)
			shade.rotation.y = m.yaw
