extends Node3D
## Damage belongs to physical points on Marge and survives a change of view.
const Kit := preload("res://game/world/mesh_kit.gd")
const Ground := preload("res://game/demo/ground.gd")
const Cab := preload("res://game/vehicle/cockpit.gd")
const PARTS := {
	"mirror0":[Vector3(-1.635,2.71,-4.34),"left mirror"],
	"mirror1":[Vector3(1.635,2.71,-4.34),"right mirror"],
	"lamp0":[Vector3(-.92,1.74,-4.79),"left headlight"],
	"lamp1":[Vector3(.92,1.74,-4.79),"right headlight"],
	"tyre":[Vector3(-1.33,.81,-3.),"front tyre"],
	"gun":[Vector3(1.02,2.27,6.94),"harpoon feed"],
	"hook":[Vector3(1.34,2.15,1.27),"buried hook"]
}
var game
var m
var camp := Node3D.new()
var damage := {}
var trim := {}
var targets := {}
var cooldown := 0.
var camp_time := 0.
var assignment := "drive"
var tick := 0.
var gravel := 0.
var tool := Node3D.new()
var bench: Dictionary
var chair := Node3D.new()
var seating := {"id":"camp_seat","frame":"world","pos":Vector3.ZERO,"radius":.58,"reach":2.3,"prompt":"Sit by the lantern","modes":["WORLD"]}
var paint := {"id":"paint","frame":"world","pos":Vector3.ZERO,"radius":.28,"reach":2.1,"prompt":"Paint Marge's panels","modes":["WORLD"]}
var panels := StandardMaterial3D.new()
var at_rest := false
var choosing := false
var saved_feet := Vector3.ZERO
var amber := 0.
var wren_watch := false
var next_ping := 0.
var repair := ""
var repairs_left := 0.
var original_sun := 0.
var original_colour := Color.WHITE
var camp_saved := false


func setup(scene) -> void:
	game = scene
	m = game.marge
	add_child(camp)
	add_child(tool)
	camp.hide()
	tool.hide()
	_build_camp()
	var spanner := Kit.begin()
	Kit.beam(spanner,Vector3(0,-.32,.05),Vector3.ZERO,.041,Cab.BRASS)
	for x in [-1.,1.]:
		Kit.beam(spanner,Vector3.ZERO,Vector3(x*.06,.046,0),.03,Cab.BONE)
	Cab.mesh(tool,"Spanner",spanner)
	for id in PARTS:
		var root := Node3D.new()
		m.body.add_child(root)
		root.position = PARTS[id][0]
		damage[id] = root
		root.hide()
		var st := Kit.begin()
		var width := .075
		var tall := .19
		if id.begins_with("lamp"):
			width = .175
			tall = .155
			root.rotation.y = PI
		elif id=="tyre" or id=="hook" or id=="gun":
			width = .16
			tall = .13
			if id!="gun": root.rotation.y = -PI/2 if id=="tyre" else PI/2
		if id.begins_with("lamp") or id.begins_with("mirror"):
			var rim := Kit.begin()
			for sign_side in [-1.,1.]:
				Kit.box(rim,Transform3D(Basis.IDENTITY,Vector3(width*sign_side,0,.021)),Vector3(.019,2*tall,.032),Cab.BRASS)
				Kit.box(rim,Transform3D(Basis.IDENTITY,Vector3(0,tall*sign_side,.021)),Vector3(2*width+.019,.019,.032),Cab.INK)
			var bezel := Cab.mesh(m.body,id+" trim",rim)
			bezel.transform = root.transform
			trim[id] = bezel
		Kit.box(st,Transform3D.IDENTITY,Vector3(width*2,tall*2,.022),Cab.INK)
		for i in 3:
			var a := Vector3(-width*.81,(i-1)*tall*.53,.016)
			Kit.beam(st,a,a+Vector3(width*.97,tall*.32,0),.014,Cab.BRASS)
			Kit.beam(st,a+Vector3(width*.97,tall*.32,0),a+Vector3(width*1.58,-.017,0),.013,Cab.BONE)
		if id=="hook":
			Kit.limb(st,Vector3.ZERO,Vector3(0,.18,.64),.043,.025,8,Cab.BRASS)
			Kit.limb(st,Vector3(0,.18,.64),Vector3(0,.18,.78),.066,.048,8,Cab.ORANGE)
		Cab.mesh(root,"Broken",st,true)
		Cab.legend(root,"FIX",Vector3(0,tall+.07,.02),.074,Color("ffbf57"))
		targets[id] = {"id":"fix_"+id,"frame":"rig","pos":root.position,"modes":["WORLD"],"prompt":"Repair "+PARTS[id][1],"radius":.56,"reach":2.65}
	game.player.interacted.connect(_interact)
	game.pickers.hull_strike.connect(_strike)
	game.pickers.raid.hooked.connect(func(_socket):
		if not game.pickers.raid.boarding and game.director.beat=="chase": break_part("hook"))
	m.crashed.connect(func(speed):
		if speed>8. and not m.safe: _strike("FRONT"))


func break_part(id: String, restoring := false) -> void:
	if m.broken.has(id) or m.safe or not PARTS.has(id): return
	if id.begins_with("lamp") and (m.broken.has("lamp0") or m.broken.has("lamp1")): return
	m.broken[id] = true
	damage[id].show()
	if trim.has(id):
		var bezel:MeshInstance3D = trim[id]
		if not restoring:
			var scrap := MeshInstance3D.new()
			scrap.mesh = bezel.mesh
			game.impacts.add_child(scrap)
			scrap.global_transform = bezel.global_transform
			var side := -1. if id.ends_with("0") else 1.
			var kick:Vector3 = m.global_basis.x*side*3.6+Vector3.UP*2.4
			if id.begins_with("lamp"): kick += m.forward()*3.
			game.impacts.board(scrap,m.forward()*m.speed+kick,scrap.global_position+Vector3.UP*.09,"Steel")
		bezel.hide()
	game.player.interactables.append(targets[id])
	if id=="tyre":
		m.wheels[0].set_meta("original_scale",m.wheels[0].scale)
		m.wheels[0].scale *= Vector3(1.07,.87,.87)
	if id.begins_with("lamp"): m.set_lights(m.lights_on)

	game.hud.hint(PARTS[id][1].capitalize()+" damaged   /   Repair outside",3.2,"component")


func _strike(zone: String) -> void:
	if cooldown>0. or m.safe: return
	cooldown = 4.
	match zone:
		"LEFT": break_part("tyre" if m.broken.has("mirror0") else "mirror0")
		"RIGHT": break_part("mirror1")
		"FRONT": break_part("lamp0" if game.run.distance<1200. else "lamp1")
		"REAR": break_part("gun")


func _interact(id: String) -> void:
	if id=="camp_seat" and m.camping:
		sit_down(not at_rest)
		return
	if id=="paint" and m.camping:
		_repaint()
		return
	if id=="camp_tools":
		_assign()
		return
	if not id.begins_with("fix_") or not repair.is_empty(): return
	var part := id.trim_prefix("fix_")
	if not m.broken.has(part) or not _near(part): return
	repair = part
	repairs_left = 1.4 if assignment!="repair" else .75
	game.sound.attached(m.body,PARTS[part][0],"ratchet",-10.,.84)
	game.hud.hint("Stay close while fixing the "+PARTS[part][1],repairs_left)


func _near(id: String) -> bool:
	return game.player.mode==game.player.Mode.WORLD and absf(m.speed)<.3 and game.camera.global_position.distance_to(damage[id].global_position)<3.15


func _fix(dt: float) -> void:
	if repair=="": return
	if not _near(repair) or game.director._failing:
		tool.hide()
		repair = ""
		game.hud.hint("Repair interrupted")
		return
	repairs_left -= dt
	tool.show()
	var at: Vector3 = damage[repair].global_position
	tool.global_position = at.lerp(game.camera.global_position,.16)
	var toward: Vector3 = game.camera.global_position-tool.global_position
	if toward.length_squared()>.001: tool.look_at(game.camera.global_position,Vector3.RIGHT if absf(toward.normalized().y)>.99 else Vector3.UP)
	tool.rotate_object_local(Vector3.BACK,sin(repairs_left*16.)*.61)
	if repairs_left>0.: return
	tool.hide()
	damage[repair].hide()
	if trim.has(repair): trim[repair].show()
	m.broken.erase(repair)
	game.player.interactables.erase(targets[repair])
	if repair=="tyre": m.wheels[0].scale = m.wheels[0].get_meta("original_scale",Vector3.ONE)
	m.set_lights(m.lights_on)
	game.sound.attached(m.body,PARTS[repair][0],"bolt",-9.,1.)
	game.hud.hint(PARTS[repair][1].capitalize()+" fixed",2.)
	repair = ""


func sit_down(on: bool) -> void:
	at_rest = on
	var p = game.player
	p.resting = on
	if on:
		saved_feet = p.global_position
		p._place(chair.global_position)
		p.yaw = m.yaw+PI*.78
		p.pitch = -.09
	else:
		p._place(saved_feet)


func _repaint() -> void:
	if choosing or game.hud.asking(): return
	choosing = true
	game.player.frozen = true
	var opts: Array[String] = ["Paint   /   Sunbleach red","Paint   /   Petrol blue","Paint   /   Leave as is"]
	game.hud.ask(opts)
	var choice: int = await game.hud.chosen
	choosing = false
	if not game.director._failing and game.director.beat!="end": game.player.frozen = false
	if choice==2 or not m.camping: return
	panels.albedo_color = Color("c45332") if choice==0 else Color("22767a")
	game.sound.cue("bolt")
	game.hud.hint("Painted the door panels and side rails",2.)


func _build_camp() -> void:
	var st := Kit.begin()
	camp.add_child(chair)
	var seat := Kit.begin()
	Kit.box(seat,Transform3D(Basis(),Vector3(0,.47,0)),Vector3(.55,.052,.49),Color("ad5636"))
	Kit.box(seat,Transform3D(Basis(Vector3.RIGHT,.14),Vector3(0,.845,.283)),Vector3(.55,.44,.05),Color("b36443"))
	for x in [-.239,.239]:
		for s in [-1.,1.]:
			Kit.beam(seat,Vector3(x,0,.24*s),Vector3(x,.48,-.24*s),.036,Cab.INK)
		Kit.beam(seat,Vector3(x,.45,.24),Vector3(x,1.07,.327),.03,Cab.BRASS)
	Cab.mesh(chair,"CampSeat",seat)
	panels.albedo_color = Color("277577")
	for s in [-1.,1.]:
		var panel : MeshInstance3D = game.keepsakes._box(m.body,Vector3(1.222*s,1.885,-3.43),Vector3(.021,.47,1.22),Cab.INK)
		panel.material_override = panels
		game.impacts.truck_skin.panels.append(panel)
		var stripe : MeshInstance3D = game.keepsakes._box(m.body,Vector3(1.336*s,2.092,2.56),Vector3(.02,.113,7.94),Cab.INK)
		stripe.material_override = panels
		game.impacts.truck_skin.panels.append(stripe)
		for k in 3:
			var decal : MeshInstance3D = game.keepsakes._box(m.body,Vector3(1.24*s,1.88,-3.71+.172*k),Vector3(.02,.31,.079),Cab.BONE)
			decal.rotation.x = -.36
			game.impacts.truck_skin.panels.append(decal)
	Kit.limb(st,Vector3(.16,.769,0),Vector3(.16,1.,0),.117,.118,12,Color("237677"))
	Kit.limb(st,Vector3(.16,.97,0),Vector3(.16,1.,0),.12,.12,12,Cab.BRASS)
	Cab.legend(camp,"PAINT",Vector3(.16,.87,.124),.053,Cab.BONE)
	for s in [-1.,1.]:
		for d in [-1.,1.]:
			Kit.beam(st,Vector3(.56*s,0,.23*d),Vector3(-.56*s,.73,.23*d),.044,Cab.INK)
	for i in 5:
		Kit.box(st,Transform3D(Basis(),Vector3(0,.741,(i-2)*.128)),Vector3(1.47,.051,.121),Color("995533").lightened(.028*i))
	Kit.box(st,Transform3D(Basis(),Vector3(-.34,.87,0)),Vector3(.48,.205,.34),Color("aa432d"))
	Kit.box(st,Transform3D(Basis(),Vector3(-.34,.975,0)),Vector3(.49,.03,.356),Cab.BRASS)
	for s in [-1.,1.]:
		Kit.beam(st,Vector3(-.34+.12*s,.99,0),Vector3(-.34+.12*s,1.07,0),.027,Cab.INK)
	Kit.beam(st,Vector3(-.46,1.07,0),Vector3(-.22,1.07,0),.027,Cab.INK)
	Kit.limb(st,Vector3(.49,.77,0),Vector3(.49,1.22,0),.105,.073,10,Cab.INK)
	Cab.mesh(camp,"FoldingBench",st)
	var lamp := Kit.begin()
	Kit.limb(lamp,Vector3(.49,.84,0),Vector3(.49,1.12,0),.12,.1,10,Color("ffce72"))
	Cab.mesh(camp,"Lantern",lamp,true)
	var glow := OmniLight3D.new()
	glow.position = Vector3(.47,1.19,0)
	glow.light_color = Color("ffaf60")
	glow.light_energy = 3.2
	glow.omni_range = 5.
	camp.add_child(glow)
	Cab.legend(camp,"CREW",Vector3(-.34,.87,.176),.069,Cab.BONE)
	bench = {"id":"camp_tools","frame":"world","pos":Vector3.ZERO,"radius":.8,"reach":2.7,"prompt":"Assign crew duties","modes":["WORLD"]}


func toggle_camp() -> void:
	if game.memories.below:
		game.hud.hint("Climb the ladder to make camp outside.")
		return
	if m.camping:
		pack_up()
		return
	if game.director.beat not in ["route","pre_chase","wally_done","frostwood","to_end"] or game.director._failing or game.player.mode==game.player.Mode.TURRET:
		game.hud.hint("Find a quiet stretch before making camp.")
		return
	if absf(m.speed)>.25 or (m.driver=="dot" and m.autopilot_speed>.1):
		game.hud.hint("Brake to a stop first.")
		return
	var at: Vector3 = m.model.to_global(Vector3(-1.76,0,8.58))
	at.y = Ground.height(at.x,at.z)
	if not game.solids.query(at.x,at.z,1.93).is_empty():
		game.hud.hint("No room for the bench behind Marge.")
		return
	m.camping = true
	m.driver = "player" if game.player.mode==game.player.Mode.SEAT else "none"
	tick = 0.
	m.speed = 0.
	m.handbrake = true
	camp_time = 0.
	camp.position = at
	camp.rotation.y = m.yaw+PI*.64
	camp.show()
	chair.global_position = camp.to_global(Vector3(-1.34,0,.71))
	chair.global_position.y = Ground.height(chair.global_position.x,chair.global_position.z)
	chair.global_rotation.y = m.yaw+PI*.78
	seating.pos = chair.to_global(Vector3(0,.61,0))
	paint.pos = camp.to_global(Vector3(.16,.9,0))
	game.player.interactables.append(seating)
	game.player.interactables.append(paint)
	bench.pos = camp.to_global(Vector3(-.34,.92,0))
	game.player.interactables.append(bench)
	game.crew.galley.brew()
	game.director.facts.camped = true
	game.sound.cue("air")
	original_sun = game.sun.light_energy
	original_colour = game.sun.light_color
	camp_saved = true
	game.hud.hint("Crew bench behind Marge   /   SERVICE on either door   /   "+camp_key()+" to pack up",7.)


func camp_key() -> String:
	return "D-pad down" if game.hud.pad else "K"


func pack_up() -> void:
	if at_rest: sit_down(false)
	m.camping = false
	if choosing and game.hud.asking(): game.hud._pick(2)
	game.player.interactables.erase(seating)
	game.player.interactables.erase(paint)
	camp.hide()
	game.player.interactables.erase(bench)
	if camp_saved:
		game.sun.light_energy = original_sun
		game.sun.light_color = original_colour
		camp_saved = false
	if not game.director._failing and game.director.beat!="end":
		game.engine_life.restart()
		if game.engine_life.cold<=0.: game.sound.cue("start")
		game.driver_life.reach("key",.7)
		if game.hud.objective_text.begins_with("Explore camp"): game.hud.objective("Drive Route Nine to the Ribs")
		game.hud.hint("Packed up   /   Ready to roll",2.)


func _assign() -> void:
	if game.hud.asking() or not m.camping or choosing: return
	choosing = true
	game.player.frozen = true
	var opts: Array[String] = ["Dot   /   Watch for incoming rams","Dot   /   Help with roadside repairs","Keep current duties"]
	if game.director.facts.wren=="stay": opts[2] = "Wren   /   "+("Return to charging the lamps" if wren_watch else "Call out approaching Stilts")
	game.hud.ask(opts)
	var pick: int = await game.hud.chosen
	choosing = false
	if pick==2 and m.camping and game.director.facts.wren=="stay":
		wren_watch = not wren_watch
		game.hud.hint("Wren   /   "+("Stilt watch" if wren_watch else "Lamp charging"))
	if not game.director._failing and game.director.beat!="end": game.player.frozen = false
	if pick<2 and m.camping:
		assignment = "watch" if pick==0 else "repair"
		game.pickers.lookout = pick==0
		game.hud.hint("Dot   /   "+("Lookout" if pick==0 else "Mechanic"))


func _process(dt: float) -> void:
	cooldown = maxf(0.,cooldown-dt)
	var sunset: bool = m.camping and m.snow_cover<.1
	amber = move_toward(amber,1. if sunset else 0.,dt/(46. if sunset else 12.))
	game.night.post.set_shader_parameter("camp_dusk",amber)
	next_ping -= dt
	if wren_watch and next_ping<=0. and game.director.beat in ["frostwood","to_end"] and not game.hud.talking():
		for stilt in game.night.stilts:
			if stilt.lit or stilt.pos.distance_to(m.position)>48.: continue
			var side := "right" if (stilt.pos-m.position).dot(m.right())>0. else "left"
			game.hud.hint("Wren   /   Movement on the "+side+"   /   [F] Lights",3.)
			game.sound.cue("static")
			next_ping = 12.
			break
	_fix(dt)
	for i in 2:
		if m.broken.has("lamp%d"%i): m.headlights[i].visible = false
	if m.camping:
		if game.director._failing or game.director.beat in ["end","chase","crossing"] or absf(m.speed)>.4:
			pack_up()
			return
		camp_time += dt
		if m.snow_cover<.1:
			var blend := smoothstep(0.,48.,camp_time)
			game.sun.light_color = original_colour.lerp(Color("ff9551"),blend)
			game.sun.light_energy = lerpf(original_sun,.52,blend)
		tick -= dt
		if tick<=0. and camp_time<18.:
			tick = 1.1+camp_time*.22
			game.sound.attached(m.body,Vector3(.65,1.2,-4.),"impact_metal_light_002",-24.,.92)
	if game.director.beat in ["end","intro"]: return
	gravel -= dt
	if absf(m.speed)>6. and gravel<=0. and (m.loose>.2 or m.hull<35.):
		gravel = randf_range(.29,.89)
		game.sound.attached(m.body,Vector3(randf_range(-1.,1.),1.,randf_range(-3.,3.)),"impact_metal_light_002",-22.,randf_range(.5,1.15))
