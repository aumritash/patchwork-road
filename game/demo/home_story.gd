extends Node3D
## Objects that travel from the workbench to Marge and her double.
const Kit := preload("res://game/world/mesh_kit.gd")
const Cab := preload("res://game/vehicle/cockpit.gd")
const Actor := preload("res://game/characters/road_actor.gd")
const NAMES := ["brass compass","little red tugboat","blue enamel swallow"]
const MEMORIES := ["June filed a nick at north so I could read it in the dark.","She made this out of the last piece of our old front door.","There used to be two. June wore the other on her collar."]
var game
var souvenirs := Node3D.new()
var samples := []
var visitor
var hatch
var elapsed := 0.
var steps := 0
var glove
var desk
var packed_quilt:MeshInstance3D
var duplicate_cup
var omen := 0.
var pieces := []
var weather: Label3D
var gauge_time := 0.

func box(st:SurfaceTool,p:Vector3,sz:Vector3,c:String) -> void:
	Kit.box(st,Transform3D(Basis(),p),sz,Color(c))

func object(parent:Node3D,i:int,at:Vector3,aged:=false) -> Node3D:
	var st := Kit.begin()
	var gold := Color("8c633a" if aged else "ffbb41")
	match i:
		0:
			Kit.limb(st,Vector3.ZERO,Vector3.UP*.05,.116,.116,18,gold)
			Kit.limb(st,Vector3.UP*.05,Vector3.UP*.057,.093,.093,18,Color("efe4bf"))
			for j in 8:
				var ray := Vector3.FORWARD.rotated(Vector3.UP,j*PI/4.)
				Kit.beam(st,Vector3.UP*.059+ray*.068,Vector3.UP*.059+ray*.09,.006,Cab.INK)
			Kit.limb(st,Vector3.UP*.065,Vector3(.036,.065,-.075),.018,.001,4,Color("b83322"))
			Kit.limb(st,Vector3.UP*.065,Vector3(-.036,.065,.075),.018,.001,4,Cab.INK)
		1:
			box(st,Vector3(0,.03,0),Vector3(.251,.061,.1),"7c392c" if aged else "c04026")
			box(st,Vector3(.021,.093,0),Vector3(.125,.073,.088),"ffdfa2")
			box(st,Vector3(.016,.103,0),Vector3(.109,.031,.09),"25454b")
			Kit.limb(st,Vector3(-.066,.051,0),Vector3(-.066,.186,0),.026,.021,9,Cab.INK)
			for x in [-.08,.087]: Kit.limb(st,Vector3(x,.04,.049),Vector3(x,.04,.063),.028,.028,9,Cab.INK)
		2:
			var blue := Color("40606a" if aged else "2b94af")
			Kit.limb(st,Vector3(0,.046,.088),Vector3(0,.062,-.08),.016,.046,9,blue)
			Kit.limb(st,Vector3(0,.061,-.08),Vector3(0,.064,-.14),.031,.001,6,gold)
			for side in [-1.,1.]:
				Kit.limb(st,Vector3(0,.053,-.03),Vector3(side*.123,.128,.047),.043,.004,6,blue)
				Kit.limb(st,Vector3(0,.04,.071),Vector3(side*.05,.04,.149),.014,.002,5,blue)
	if aged:
		for j in 4: box(st,Vector3(-.069+j*.045,.02,.062),Vector3(.024,.014,.014),"724a34")
	var obj := Cab.mesh(parent,NAMES[i],st)
	obj.position = at
	return obj

func setup(scene) -> void:
	game = scene
	game.marge.body.add_child(souvenirs)
	packed_quilt = preload("res://game/demo/berth.gd").quilt(souvenirs)
	packed_quilt.position = Vector3(.84,preload("res://game/vehicle/rig_builder.gd").FLOOR_V+1.711,3.68)
	packed_quilt.rotation.y = PI
	game.player.interacted.connect(_use)
	var st := Kit.begin()
	box(st,Vector3(.81,2.342,-4.035),Vector3(.48,.035,.27),"75442e")
	Cab.mesh(souvenirs,"Dashboard ledge",st)
	for i in 3:
		pieces.append(object(souvenirs,i,Vector3(.81,2.36,-4.035)))
	game.player.interactables.append({"id":"token","frame":"rig","modes":["RIG"],"pos":Vector3(.81,2.45,-4.03),"prompt":"Remember June","reach":2.05,"radius":.26})
	st = Kit.begin()
	for side in [-1.,1.]:
		Kit.limb(st,Vector3(.072*side,0,0),Vector3(.072*side,.019,0),.072,.072,14,Cab.INK)
		Kit.limb(st,Vector3(.072*side,.019,0),Vector3(.072*side,.023,0),.036,.036,10,Cab.BRASS)
	box(st,Vector3(.0,-.045,0),Vector3(.32,.09,.16),"86412d")
	desk = Cab.mesh(souvenirs,"Starlite reels",st)
	desk.position = Vector3(-.88,2.44,-1.69)
	st = Kit.begin()
	for i in 10:
		box(st,Vector3(0,0,i*.09),Vector3(.61,.021,.09),["ce8d25","2d6770","d5b77a"][i%3])
	var rug := Cab.mesh(souvenirs,"Bus blanket",st)
	rug.position = Vector3(.73,1.855,3.42)
	st = Kit.begin()
	box(st,Vector3(.39,2.36,-4.15),Vector3(.337,.136,.057),"182f34")
	var meter := Cab.mesh(souvenirs,"WX gauge",st)
	weather = Cab.legend(meter,"WX",Vector3(.39,2.36,-4.116),.041,Cab.BONE)
	st = Kit.begin()
	Kit.limb(st,Vector3.ZERO,Vector3.UP*.148,.058,.071,12,Color("edc992"))
	Kit.limb(st,Vector3.UP*.148,Vector3.UP*.152,.059,.06,12,Cab.INK)
	for j in 6:
		var a := Vector3(.069,.078,0)+Vector3.UP.rotated(Vector3.BACK,-j*PI/6.)*.046
		Kit.beam(st,a,Vector3(.069,.078,0)+Vector3.UP.rotated(Vector3.BACK,-(j+1)*PI/6.)*.046,.016,Cab.BONE)
	duplicate_cup = Cab.mesh(souvenirs,"Second cup",st)
	duplicate_cup.position = Vector3(-.89,2.36,-4.07)
	duplicate_cup.hide()
	restore()

func restore() -> void:
	var f = game.director.facts
	packed_quilt.visible = f.has("quilt")
	var i:int = f.get("token",-1)
	for j in 3: pieces[j].visible = i==j
	souvenirs.get_node("Dashboard ledge").visible = i>=0
	desk.visible = f.has("aside0")
	souvenirs.get_node("Bus blanket").visible = f.has("aside1")
	weather.get_parent().visible = f.has("aside2")
	if f.has("aside3") and not f.has("relay_charged"):
		f.relay_charged = true
		game.marge.charge = minf(100.,game.marge.charge+25.)

func garage(h) -> void:
	var st := Kit.begin()
	box(st,Vector3(-5.85,1.41,-5.78),Vector3(.4,2.83,.17),"986342")
	for j in 5:
		var y := 1.34+.097*j
		box(st,Vector3(-5.8,y,-5.875),Vector3(.19,.012,.013),"30231b")
		h._sign(h,str(14+j),Vector3(-5.957,y,-5.887),.045,true)
	h._sign(h,"KID",Vector3(-5.85,1.91,-5.882),.073,true)
	box(st,Vector3(-3.11,1.97,-5.706),Vector3(.64,.48,.023),"dfbf83")
	for j in 4: box(st,Vector3(-3.31+j*.117,1.944,-5.724),Vector3(.081,.121,.012),"476265")
	h._sign(h,"37    /    SHORTWAVE",Vector3(-3.11,2.126,-5.732),.041,true).modulate = Cab.INK
	box(st,Vector3(-5.13,1.21,-6.1),Vector3(.94,.15,.36),"613927")
	h._sign(h,"FOR   YOUR   BIRTHDAY",Vector3(-5.13,1.222,-6.289),.046,true)
	for j in 3: samples.append(object(h,j,Vector3(-5.44+.308*j,1.292,-6.1)))
	for j in 2:
		var a := Vector3(-4.36+j*.41,2.63,-5.62)
		box(st,a,Vector3(.37,.39,.043),"ffdda1")
		box(st,a+Vector3(0,.02,-.03),Vector3(.32,.29,.025),"699095")
		box(st,a+Vector3(0,-.064,-.051),Vector3(.32,.119,.014),"96583b")
		for k in 2:
			var x := -.073+.14*k
			Kit.limb(st,a+Vector3(x,-.091,-.07),a+Vector3(x,.015+j*.022,-.07),.048,.033,7,Color("603a2c"))
			Kit.limb(st,a+Vector3(x,.044+j*.022,-.071),a+Vector3(x,.044+j*.022,-.078),.038,.038,9,Cab.INK)
	box(st,Vector3(-6.15,1.45,-2.36),Vector3(.158,2.91,2.13),"192b30")
	Cab.mesh(h,"The old workshop",st)
	hatch = Node3D.new()
	h.add_child(hatch)
	st = Kit.begin()
	box(st,Vector3(-6.,1.44,-2.36),Vector3(.12,2.9,2.09),"ab4e2e")
	for j in 4: box(st,Vector3(-5.91,1.77+.084*j,-2.36),Vector3(.08,.043,.67),"352d26")
	Cab.mesh(hatch,"Crew door",st)
	h._glow(Vector3(-3.11,2.66,-3.43),4.1,Color("ffcc97"),1.23)
	visitor = Actor.new("DOT","stand")
	h.add_child(visitor)
	visitor.passenger = true
	visitor.hide()
	st = Kit.begin()
	box(st,Vector3.ZERO,Vector3(.14,.046,.135),"bf7937")
	for j in 4: box(st,Vector3(-.053+j*.036,0,.086),Vector3(.031,.038,.112-j*.01),"d5984b")
	glove = Cab.mesh(h,"Lost glove",st)
	glove.position = Vector3(-2.35,.094,-5.86)

func choose(h) -> void:
	var p = game.player
	p.frozen = true
	game.hud.objective("June left three gifts. Take one for the road.")
	var choices:Array[String] = ["Take the brass compass","Take the little red tugboat","Take the blue enamel swallow"]
	game.hud.ask(choices)
	var i:int = await game.hud.chosen
	game.director.facts["token"] = i
	samples[i].hide()
	restore()
	p.frozen = false
	game.hud.hint(MEMORIES[i],5.)
	game.hud.objective("Pull the red tab on the canvas" if game.director.facts.has("quilt") else "Pull the red tab   ·   You can pack the quilt by the window")
	game.sound._motif("HOME")
	game.sound.attached(h,Vector3(-5.,1.,-2.3),"ratchet",-11.,.63)
	h.create_tween().tween_property(hatch,"position:z",2.13,.87)

func _use(id:String) -> void:
	if id=="shortwave_chat": _talk()
	if id=="token":
		var i:int = game.director.facts.get("token",-1)
		game.hud.hint(MEMORIES[i] if i>=0 else "June kept her keys here.",5.)

func _process(dt:float) -> void:
	_road(dt)
	var f = game.director.facts
	if is_instance_valid(visitor) and f.has("token"):
		if game.home.stage>=4:
			visitor.hide()
			glove.hide()
		else:
			elapsed += dt
			var t := clampf((elapsed-.46)/2.73,0.,1.)
			visitor.visible = t>0.
			visitor.position = Vector3(-5.83+3.16*t,.064,-2.28+.63*t)
			visitor.rotation.y = lerpf(-1.77,.22,smoothstep(.82,1.,t))
			visitor.perform(dt,game.hud.current_who=="DOT" and game.hud.talking(),game.camera.global_position,game.hud.mouth_open())
			visitor.walk(t*PI*5.,smoothstep(0.,.06,t)*(1.-smoothstep(.93,1.,t)))
			if int(t*5.)>steps:
				steps += 1
				game.sound.attached(visitor,Vector3.ZERO,"footstep_wood_003",-12.,.92)
			if elapsed>3.4 and not f.has("dot_arrived") and not game.hud.talking():
				f.dot_arrived = true
				game.hud.caption("DOT","I’ll get the other door. You take her out.")
	if weather.get_parent().visible:
		gauge_time -= dt
		if gauge_time<=0.:
			gauge_time = .4
			weather.text = "ICE   %d%%"%roundi(game.marge.ice*100.) if game.marge.snow_cover>.1 else "GRIP   %d%%"%roundi(game.marge.grip*100.)
	if game.director.beat=="frostwood" and not game.memories.below and f.has("coffee") and not f.has("cup_echo") and game.night.night>.48 and not game.hud.talking() and not game.player.frozen:
		f.cup_echo = true
		omen = 8.
		duplicate_cup.show()
		game.sound.attached(duplicate_cup,Vector3.ZERO,"bolt",-12.,1.6)
		game.hud.caption("DOT","Kid, did you move my mug? Mine’s still here.")
	if omen>0.:
		omen -= dt
		if omen<=0.: duplicate_cup.hide()

var wren_chat := {"id":"shortwave_chat","frame":"rig","modes":["RIG"],"pos":Vector3.ZERO,"prompt":"Talk to Wren","reach":2.26,"radius":.41}
var scout:Node3D
var sent := false
var scout_z := 0.
var dusk := 0.
var lamps
var echo_age := 0.
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const Threats := preload("res://game/world/threats.gd")

func _talk() -> void:
	var d = game.director
	var h = game.hud
	if not game.marge.camping or h.asking() or h.talking() or game.player.frozen: return
	game.player.frozen = true
	var options:Array[String] = ["What did the patrol want?","What would you build in here?","Let her work"]
	if d.facts.has("aside3"): options[0] = "Did you ever work at KID FM?"
	h.ask(options)
	var answer:int = await h.chosen
	if answer==0 and d.facts.has("aside3"):
		h.caption("WREN","I used to sit under the desk with the headphones on. You can hear the ship breathe through those wires.")
		d.facts.fm_chat = true
	elif answer==0:
		h.caption("WREN","Names, mostly. Mine was on their list twice. Once in my handwriting.")
		d.facts.patrol_chat = true
	elif answer==1:
		h.caption("WREN","I’d put a little round window over the desk. You miss the sky with your head in a radio.")
		d.facts.window = true
	if answer!=2: await h.lines_done
	game.player.frozen = false

func _scout(dt:float) -> void:
	var m = game.marge
	var d = game.director
	var z:float = m.position.z
	if d.beat!="pre_chase" or z<24. or z>305.:
		if is_instance_valid(scout):
			scout.queue_free()
			scout = null
		return
	if not is_instance_valid(scout):
		scout = Threats.buggy(77)
		add_child(scout)
		scout_z = z+76.
		scout.reset_physics_interpolation()
	var gap := lerpf(66.,13.,smoothstep(0.,1.,(305.-z)/171.))
	gap += 64.*(1.-smoothstep(25.,99.,z))
	var before := scout_z
	scout_z = move_toward(scout_z,z+gap,dt*maxf(5.,m.speed+7.))
	var pos := Route.point(scout_z)-Route.right(scout_z)*(3.2+.44*sin(z*.049))
	pos.y = Ground.height(pos.x,pos.z)
	scout.position = pos
	scout.basis = Basis.looking_at(Route.forward(scout_z))
	var moving := absf(before-scout_z)>.03
	scout.get_node("Dust").emitting = moving
	for child in scout.get_children():
		if child.has_meta("radius"): child.rotation.x += (scout_z-before)/.51
	if z<224. and not sent and not game.hud.talking() and not m.camping and not game.player.frozen:
		sent = true
		game.sound.attached(scout,Vector3.UP,"horn",-9.,.73)
		game.hud.caption("DOT","Left mirror. See that cage? He’s matching our speed.")
		game.hud.hint("Check behind you   /   "+("LB" if game.hud.pad else "M"),3.)
	if z<116. and not d.facts.has("scout_signal"):
		d.facts.scout_signal = true
		game.sound.attached(scout,Vector3.UP,"static",-8.,1.21)
		game.sound.attached(m.body,Vector3(-.85,3.,-2.),"static",-15.,.84)

func _road(dt:float) -> void:
	var d = game.director
	var m = game.marge
	var p = game.player
	_scout(dt)
	var chat:bool = m.camping and d.facts.wren=="stay" and d._wren_radio.visible
	if chat and wren_chat not in p.interactables:
		wren_chat.pos = d._wren_radio.position+Vector3.UP*.66
		p.interactables.append(wren_chat)
	if not chat and wren_chat in p.interactables: p.interactables.erase(wren_chat)
	if d.beat!="frostwood" or game.memories.below or d._failing:
		if lamps: lamps.hide()
		return
	if not m.lights_on and game.night.night>.44: dusk += dt
	if dusk>2.6 and not d.facts.has("tail_lights") and not game.hud.talking() and not p.frozen:
		d.facts.tail_lights = true
		lamps = Node3D.new()
		add_child(lamps)
		var st := Kit.begin()
		for s in [-1.,1.]:
			Kit.limb(st,Vector3(s,1.73,0),Vector3(s,1.73,-.07),.22,.21,12,Color("ffd08a"))
			var l := SpotLight3D.new()
			lamps.add_child(l)
			l.position = Vector3(s,1.73,-.12)
			l.light_color = Color("ffbb77")
			l.spot_range = 25.
			l.light_energy = 4.1
			l.rotation.x = -.14
		Cab.mesh(lamps,"Borrowed headlights",st,true)
		game.sound.attached(lamps,Vector3.UP,"horn",-10.,.91)
		game.hud.hint("Two lights behind us.   /   "+("LB" if game.hud.pad else "M")+"   Mirror",3.)
	if lamps and lamps.visible:
		echo_age += dt
		var z:float = m.position.z+lerpf(29.,12.,smoothstep(0.,4.,echo_age))
		lamps.position = Route.point(z)
		lamps.position.y = Ground.height(lamps.position.x,z)
		lamps.basis = Basis.looking_at(Route.forward(z))
		if m.lights_on or echo_age>5.5: lamps.hide()
