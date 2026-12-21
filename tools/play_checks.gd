extends SceneTree
## Run with godot --headless --fixed-fps 30 --script tools/play_checks.gd
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failures += 1
	else:
		print("PASS ", description)

func run() -> void:
	var game = preload("res://game/demo/demo.tscn").instantiate()
	root.add_child(game)
	var p = game.player
	var truck = game.marge
	var hud = game.hud
	await process_frame
	await process_frame
	check(hud._card.visible and not hud._prompt.visible, "Title is clear of interaction prompts")
	check((game.dust.layers & game.rear.cull_mask) == 0, "Mirror excludes Marge's dust")
	# Fixed trim must leave the reveal clear when the animated curtain opens.
	var opening := AABB(Vector3(.35,2.07,3.22), Vector3(.16,.69,.74))
	var clear_bunk := true
	for part in game.keepsakes.get_children():
		if part is MeshInstance3D and part.mesh is BoxMesh and opening.intersects(part.transform * part.get_aabb()):
			clear_bunk = false
	check(clear_bunk, "Fixed cabin panels leave Wren's bunk opening clear")
	await create_timer(3.7).timeout
	check(game.director.ignition=="tape" and p.frozen and truck.speed==0., "Marge waits for the driver")
	game.director.turn_key()
	check(game.director.ignition=="key" and hud.current_who=="JUNE" and hud.portrait.visible,"Cassette starts before the engine")
	game.director.turn_key()
	check(not p.frozen and truck.driver=="player" and game.director.beat=="route","Ignition hands control to the driver")
	p.interacted.emit("leave_seat")
	p.interacted.emit("door_out")
	p.yaw = 1.4
	p.pitch = .7
	var outside: Vector3 = truck.to_local(p.global_position)
	var hull_shape = truck.get_node("HullCollider").get_child(0)
	check(outside.z > hull_shape.position.z + hull_shape.shape.size.z*.5 + p.capsule.shape.radius, "Rear exit clears the scaled hull")
	var route := preload("res://game/world/route.gd")
	var ground := preload("res://game/demo/ground.gd")
	check(ground.on_road(route.x_at(250.)+route.ROAD_HALF_WIDTH-.05,250.) and not ground.on_road(route.x_at(250.)+route.ROAD_HALF_WIDTH+1.,250.), "Paved traction follows the wider highway")
	p.interacted.emit("door_in")
	var eye_height: float = (p.view_transform().origin-truck.body.to_global(p.global_position-preload("res://game/demo/cabin_proxy.gd").ORIGIN)).length()
	check(is_equal_approx(eye_height,p.EYE) and p.view_transform().basis.get_scale().is_equal_approx(Vector3.ONE), "Boarding keeps the same eye height and camera scale")
	check(absf(p.yaw)<.01 and absf(p.pitch)<.2, "Cabin entry faces down the aisle")
	p.interacted.emit("ladder")
	p.interacted.emit("turret")
	var cradle = truck.turret.get_node("TurretMesh")
	p.pitch = .45
	p.sync_launcher()
	check(cradle.get_child_count()>0 and absf(cradle.rotation.x-.45)<.001, "Winch rides the elevated cradle")
	p.interacted.emit("leave_turret")
	for i in 5: await process_frame
	check(p.focus.get("id","")=="hatch", "Hatch is immediately usable on leaving the gun")
	p.interacted.emit("hatch")
	p.interacted.emit("seat")
	truck.steer = .3
	truck.speed = 12.
	truck._animate(0.)
	check(not truck.steering.transform.is_equal_approx(Transform3D.IDENTITY) and truck.steering.transform.is_equal_approx(truck.hands.transform), "Wheel and gloves turn together")
	check(absf(truck.pointers[1].rotation.z)<1., "Speed needle follows the truck")
	var saved_cab := [truck.fuel,truck.charge,truck.lights_on,truck.brownout]
	truck.speed = 50./3.6
	truck.fuel = 8.
	truck.charge = 72.
	truck.lights_on = true
	truck.brownout = true
	truck._animate(0.)
	hud.set_gauges(truck.speed,truck.hull,true,true,true)
	check(absf(truck.pointers[1].rotation.z)<.001 and hud._speed.text=="50","Half-scale needle and HUD agree at 50 km/h")
	check(truck.beam_lamp.text=="OUT" and truck.fuel_readout.text=="8" and truck.charge_readout.text=="72","Live fuel, battery and lighting instruments")
	truck.speed = -3.4
	for lock in [-.6,.6]:
		truck.steer = lock
		truck._animate(0.)
		for i in 2:
			var limb = truck.hands.get_child(i)
			var fixed_point = truck.hands.transform*limb.get_node("Upper").position
			check(fixed_point.distance_to(Vector3(-.55+(i*2-1)*.206,2.535,-3.155))<.001,"Shoulder stays fixed at full lock")
	hud.set_gauges(truck.speed,truck.hull,true,true,true)
	check(truck.gear_lamp.text=="R" and hud._ratio.text=="R" and hud._speed.text=="12","Reverse gear and unsigned road speed")
	truck.fuel = saved_cab[0]
	truck.charge = saved_cab[1]
	truck.lights_on = saved_cab[2]
	truck.brownout = saved_cab[3]
	truck.speed = 12.
	truck.steer = .3
	truck._animate(0.)
	p.interacted.emit("leave_seat")
	p.interacted.emit("door_out")
	check(p.mode == p.Mode.RIG and truck.autopilot_speed==0., "Door requests a stop before disembarking")
	p.interacted.emit("ladder")
	p.interacted.emit("turret")
	truck.damage(17.)
	check(truck.cracked_glass.visible and truck.guard.visible, "Minor damage cracks the windshield")
	truck.damage(30.)
	check(truck.bent_guard.visible and not truck.guard.visible and not truck.exhaust_leak.emitting, "Guard buckles before the engine smokes")
	truck.damage(30.)
	check(truck.exhaust_leak.emitting, "Critical damage vents smoke")
	truck.damage(110.)
	await create_timer(4.6).timeout
	check(p.mode==p.Mode.SEAT and truck.driver=="player" and not p.frozen, "Checkpoint restores player control")
	check(truck.hands.visible and game.dot_node.position.x>0, "Dot returns to the passenger seat after a wreck")
	check(absf(truck.body.rotation.x)<.1 and absf(truck.body.rotation.z)<.1 and truck.hull==70., "Checkpoint resets suspension and hull")
	check(truck.guard.visible and not truck.bent_guard.visible and not truck.exhaust_leak.visible and truck.cracked_glass.visible, "Recovery leaves only glass damage at 70 hull")
	hud.hint("Turn on headlights",5.,"lights")
	truck.set_lights(true)
	await process_frame
	await process_frame
	check(hud._hint.text.is_empty(),"Lighting warning clears when lights are switched on")
	hud.hint("Next objective")
	await process_frame
	check(hud._hint.text=="Next objective","Lights leave unrelated hints alone")
	truck.place_on_road(344.)
	truck.speed = 5.3
	truck.throttle = 1.
	truck._drive(.02)
	check(truck.gear == 1 and truck.shift_left > 0., "Upshift begins above the threshold")
	truck.speed = 4.9
	truck.shift_left = 0.
	truck._drive(.02)
	check(truck.gear == 1, "Small speed fluctuations hold the gear")
	truck.position += truck.right()*8.
	truck.speed = 11.
	truck.steer_in = 1.
	for i in 10: truck._drive(.016)
	check(truck._side_speed < -.05 and absf(truck._side_speed)<1.5, "Loose ground allows bounded lateral slip")
	truck._settle(.016)
	check(truck.seat_offset.length() > 0. and truck.seat_offset.length() < .08, "Driver inertia stays within the seat")
	truck.place_on_road(344.)
	check(truck.gear==0 and truck._side_speed==0. and truck.seat_offset.is_zero_approx(), "Recovery resets slip, gear and seat")
	var pack = game.pickers
	pack.clear()
	pack.spawn_wave(6,55.)
	check(pack.alive()==5, "No more than five active Pickers")
	var lanes = {}
	for buggy in pack.buggies: lanes[str(buggy.slot)] = true
	check(lanes.size()==5,"All five buggies have distinct formation targets")
	check(game.director.CHASE_Z-game.director.Seam.boundary()>=900.,"Long chase covers at least 900 metres of road")
	check(game.gun.SPEED*0.3<20.,"A bolt remains visible on a twenty metre shot")
	var target = pack.buggies[1]
	var aim = target.pos + Vector3.UP*.9
	for i in 3: pack.harpoon_hit(aim)
	check(target.hp==1 and target.state=="chase" and target.smoke!=null and target.retreat>0. and pack.alive()==5, "Three hits leave a smoking Picker")
	pack.harpoon_hit(aim)
	check(pack.debris.size()>=2 and target.wheels.size()==3,"Armour and wheel separate on a harpoon kill")
	check(game.run.scrap>0,"Player wrecks yield salvage")
	check(target.state=="wreck" and pack.alive()==4, "Fourth hit wrecks a Picker")
	var ram_time = pack._ram_timer
	check(not pack.reinforce(.4) and pack.reinforce(1.) and pack.alive()==5, "Replacement fills the open slot after a delay")
	check(pack.buggies.back().slot==target.slot and ram_time==pack._ram_timer,"Replacement preserves formation and ram timing")
	pack.clear()
	truck.place_on_road(-940.)
	check(not pack.reinforce(2.) and pack.alive()==0, "No reinforcements in Frostwood")
	truck.place_on_road(140.)
	pack.spawn_wave(3,14.)
	var line = pack.raid
	var hook = pack.buggies.filter(func(b): return b.kind==1).front()
	var sail = pack.buggies.filter(func(b): return b.kind==2).front()
	line.launch(hook,truck)
	line.advance(.8,truck)
	check(truck.cable_drag>0. and line.visible, "Tow cable applies drag")
	pack.harpoon_hit(line.anchor.lerp(line.tip,.6))
	check(truck.cable_drag==0. and not line.visible,"Cutting the line restores drive")
	line.launch(sail,truck)
	line.advance(1.8,truck)
	check(line.rider.visible and pack.harpoon_hit(line.rider.position) and not line.visible,"Shoot the boarder off the cable")
	line.launch(hook,truck)
	line.advance(.9,truck)
	pack.disengage()
	check(truck.cable_drag==0. and not line.visible and pack.alive()==0,"Crossing releases every line")
	pack.clear()
	var prev_hull = truck.hull
	p.interacted.emit("patch")
	check(truck.hull==minf(prev_hull+25.,100.),"Patch plates restore hull")
	p.interacted.emit("patch")
	check(game.director.facts.patches==1,"Each patch consumes one plate")
	check(truck.wheels.size()==8 and truck.body.has_node("CrewSeat2"),"Extended truck has a fourth axle and rear crew mounts")
	var night = game.night
	var sentinel = night.stilts[3]
	night.night = 1.
	truck.place_on_road(-1105.)
	truck.set_lights(false)
	sentinel.wait = 0.
	night.lesson_left = night.LESSON_TIME
	night._step(sentinel,.15)
	check(sentinel.t==1.,"The pack waits for the first crossing lesson")
	night.lesson_left = 0.
	night._step(sentinel,.02)
	night._step(sentinel,.12)
	var legs = sentinel.node.get_node("Skeleton")
	var pose = legs.shins[0].global_transform
	var phase = sentinel.t
	check(phase>0 and phase<1,"Stilt starts a stride in darkness")
	truck.set_lights(true)
	truck.position.x += 3.
	night._step(sentinel,.08)
	check(sentinel.t==phase and legs.shins[0].global_transform.is_equal_approx(pose),"Headlights freeze the entire pose")
	truck.set_lights(false)
	night._step(sentinel,.08)
	check(sentinel.t>phase and not legs.shins[0].global_transform.is_equal_approx(pose),"Stilt resumes its stride in darkness")
	# One brief outage must not be enough to land a blow.
	var saved_position = truck.position
	var hull_before = truck.hull
	truck.position = sentinel.pos + Vector3.BACK*6.
	night._step(sentinel,.42)
	check(sentinel.windup>0. and truck.hull==hull_before,"A fuse flicker leaves time to react")
	truck.set_lights(true)
	night._step(sentinel,.02)
	check(sentinel.windup==0. and truck.hull==hull_before,"Restoring light cancels the strike")
	truck.position = saved_position
	truck.set_lights(false)
	# Verify that the actual shortwave interaction resolves voiced takes.
	game.director.facts["relay_kit"] = "taken"
	var seen := {}
	for i in 3:
		hud.clear_lines()
		game.crew.scan_wait = 0.
		p.interacted.emit("scan")
		var take: String = hud.Cast.TAKES.get(hud._line_text.text,"")
		if take.begins_with("fm_") and ResourceLoader.exists("res://assets/voices/"+take+".wav"):
			seen[take] = true
	check(seen.size()==3 and hud.voice_misses==0,"Three shortwave calls have distinct voiced takes")
	hud.clear_lines()
	hud.say("JUNE",hud.Cast.TAKES.find_key("june_46"))
	check(hud._line_speaker.text=="JUNE" and hud._source.text=="RECORDED TAPE", "June is identified as a recording")
	hud.clear_lines()
	hud.say("TRANSMISSION",hud.Cast.TAKES.find_key("transmission_13"))
	check(hud._source.text=="LIVE RADIO" and hud._line_speaker.text=="UNKNOWN CALLER","The imitation stays anonymous on live radio")
	hud.warn(hud.Cast.TAKES.find_key("dot_45"),true)
	check(hud.current_who=="DOT" and hud._lines.size()==1,"Safety cue preempts a live transmission")
	hud.cancel_dark_warning()
	hud._process(.2)
	check(hud.current_who=="TRANSMISSION" and hud._lines.is_empty(),"Lighting up cancels the warning and resumes the interrupted line")
	hud.clear_lines()
	var before = hud.tapes.size()
	hud.say("JUNE",hud.Cast.TAKES.find_key("june_53"))
	hud.warn(hud.Cast.TAKES.find_key("dot_82"))
	hud._next_line()
	check(hud.current_who=="JUNE" and hud.tapes.size()==before+1 and hud.pause_after>.6,"Interrupted tape resumes once without duplicating the log")
	hud.clear_lines()
	hud.say("KITE",hud.Cast.TAKES.find_key("kite_74"))
	check(hud.speech.low.cutoff_hz==4200 and hud.pause_after<.15,"Picker radio uses a narrow band and a short beat")
	hud.warn(hud.Cast.TAKES.find_key("dot_82"))
	check(hud._lines.is_empty() and hud.speech.low.cutoff_hz>16000,"A warning drops stale combat chatter and resets the filter")
	hud.clear_lines()
	hud.wren_known = false
	hud.say("WREN","Please... don't open it yet.")
	check(hud._line_speaker.text=="HIDDEN VOICE" and not hud.portrait.visible,"Bunk voice does not give away Wren's name")
	hud.clear_lines()
	hud.say("WREN","First town. Okay. I'm Wren.")
	check(hud._line_speaker.text=="WREN" and hud.portrait.visible,"Wren is named on her introduction")
	hud.clear_lines()
	var voice = hud.speech
	game.director.curtain.scale.z = 1.
	voice.locate(game,"WREN")
	var muffled = voice.low.cutoff_hz
	game.director.curtain.scale.z = .12
	voice.locate(game,"WREN")
	check(muffled<4000 and voice.low.cutoff_hz>12000,"Curtain opens up Wren's voice")
	var bunk = voice.global_position
	voice.locate(game,"DOT")
	check(voice.global_position.distance_to(bunk)>4.,"Bunk and cab have separate voice positions")
	hud.pad = true
	hud.show_stilts(true,false,false,false,0)
	check(hud._stilt_panel.visible and hud._stilt_text.text.contains("[Y]"),"Stilt guide shows the gamepad binding")
	hud.pad = false
	hud.show_stilts(true,false,false,false,0)
	check(hud._stilt_text.text.contains("[F]"),"Stilt guide shows the keyboard binding")
	hud.show_stilts(true,true,false,false,0)
	check(not hud._stilt_title.text.contains("FROZEN"),"Lights alone do not claim a freeze")
	hud.show_stilts(true,true,false,false,2)
	check(hud._stilt_title.text=="2 STILTS FROZEN","Guide confirms frozen creatures")
	hud.show_stilts(true,true,true,true,0)
	hud.set_gauges(0.,100.,true,true,true)
	check(hud._stilt_title.text=="LIGHTS CUT OUT" and hud._lights.text=="POWER LOST","Both light displays acknowledge an outage")
	hud.show_stilts(false,true,false,false,0)
	check(not hud._stilt_panel.visible,"Stilt guide clears outside Frostwood")
	for actor in [game.dot_node,game.director._wren,game.director._van.get_node("Wally")]:
		check(actor.skeleton!=null and actor.skeleton.find_bone("Neck")>=0,"Neck rig on "+str(actor.name))
	var seller = game.director._van.get_node("Wally")
	var planted:Vector3 = seller.legs.get_bone_pose_position(0)
	for j in 100: seller.perform(.1,false,seller.global_position+Vector3(1.,1.6,0.),Vector2.ZERO)
	check(seller.legs.get_bone_pose_position(0).is_equal_approx(planted) and absf(seller.spine.position.x)<.001,"Wally stays planted for an entire idle cycle")
	truck.place_on_road(game.night.stilts[0].home.z+game.night.CROSSING-50.)
	game.night._physics_process(.016)
	check(not game.night.encounter_active() and not game.night.stilts[0].node.visible and game.night.frozen_count==0,"No silhouettes or Stilt alert at the border")
	truck.place_on_road(game.night.stilts[0].home.z+51.)
	check(game.night.encounter_active(),"Stilts wait until inside Frostwood")
	truck.set_lights(false)
	var stilt = game.night.stilts[0]
	game.night._step(stilt,.32)
	var stride_pose = stilt.pos
	for actor in [game.dot_node,game.director._wren,game.director._van.get_node("Wally")]:
		check(actor.jaw.mesh.get_surface_count()==1 and actor.jaw.mesh.get_blend_shape_count()==6 and actor.jaw.mesh.surface_get_array_len(0)>14000,"Articulated mouth on "+actor.role)
		for id in ["Speak","Purse","Smile","Guard","Blink","Lift"]:
			check(actor.jaw.find_blend_shape_by_name(id)>=0,"Facial control "+id+" on "+actor.role)
		actor.jaw.pose(.25,Vector2(.8,.32))
		check(actor.jaw.get_blend_shape_value(1)>.2 and actor.jaw.get_blend_shape_value(0)>.3,"Open and rounded vowels on "+actor.role)
		actor.jaw.pose(.25,Vector2.ZERO)
		check(actor.face_paint!=null and actor.jaw.material_override==actor.face_paint,"Painted face on "+actor.role)
		check(actor.jaw.mesh.get_aabb().size.y>.25 and actor.jaw.mesh.get_aabb().size.z>.15,"Speech moves the full face on "+actor.role)
	var radio = game.director._wren_radio
	check(radio.jaw.mesh==game.director._wren.jaw.mesh and radio.face_paint!=game.director._wren.face_paint,"Wren keeps her sculpt and independent expressions at the radio")
	for take in ["dot_76","wally_23","wren_81"]:
		hud.speech.select_take(take)
		check(hud.speech.frames.size()>24 and hud.speech.frames[0]==0,"Lip track has a silent onset for "+take)
	var d = game.director
	d.stilt_stage = "approach"
	d._first_stilt()
	check(d.stilt_stage=="listen" and not hud.talking(),"Biscuit reacts before Dot speaks")
	d.stilt_delay = 0.
	d._first_stilt()
	check(hud._line_text.text=="Wait. Look at the road.","Dot draws attention to the crossing")
	hud.clear_lines()
	d._first_stilt()
	check(hud.active_line.get("needs_dark",false),"Dot asks for headlights during an unlit crossing")
	hud.cancel_dark_warning()
	hud._process(.2)
	truck.brownout=false
	truck.set_lights(true)
	var initial_prints = game.night.footprints
	game.night._step(stilt,.32)
	check(game.night.footprints==initial_prints,"No new tracks under a frozen Stilt")
	check(stilt.t>0. and stilt.t<1. and stilt.lit and stride_pose==stilt.pos,"Headlights stop the first crossing mid-stride")
	d._first_stilt()
	check(hud._line_text.text=="See that?","Confirmation follows a real mid-stride freeze")
	hud.clear_lines()
	d._first_stilt()
	check(hud._line_text.text=="They can't move in the light." and d.stilt_stage=="done","Dot explains the rule after the demonstration")
	hud.clear_lines()
	d.stilt_stage="listen"
	d._first_stilt()
	check(d.stilt_stage=="noticed" and not hud.active_line.get("needs_dark",false),"Already-lit approach skips the command")
	hud.clear_lines()
	truck.brownout=true
	game.night._step(stilt,.32)
	check(not stilt.lit and stride_pose!=stilt.pos,"The crossing resumes on power loss")
	d.stilt_stage="watch"
	d._first_stilt()
	check(not hud.talking(),"A power cut never tells the driver to switch on lights already on")
	truck.set_lights(false)
	d.stilt_stage="asked"
	d._first_stilt()
	check(hud._line_text.text=="They can't move in the light." and hud.voice_misses==0,"Dark approach gets the rule without a false freeze")
	hud.clear_lines()
	game.player.sit()
	game.director.beat="route"
	game.keepsakes.rest=0.
	game.crew.pet_time=0.
	game.night.night=0.
	game.camera.global_position=truck.body.to_global(Vector3(0,2.86,-3.2))
	for i in 350: game.keepsakes._dog(.02)
	check(game.keepsakes.waypoint==3 and game.keepsakes.direction==-1,"Biscuit reaches the back of the cabin")
	p.stand_from_seat()
	p.frozen = false
	p.conversation_frame = null
	game.camera.global_position = truck.body.get_global_transform_interpolated()*(game.biscuit.position+Vector3(.8,1.28,.02))
	game.crew._interact("pet")
	game.crew._stroke(.9)
	check(game.crew.pet_hand.visible and game.crew.fingertips.size()==4,"Gloved hand reaches Biscuit at his second resting spot")
	p.sit()
	game.crew._stroke(.05)
	check(not game.crew.pet_hand.visible and game.crew.pet_time==0.,"Returning to the wheel releases the petting pose")
	check(game.dot_node.legs.get_bone_count()==6,"Cab crew have articulated knees and boots")
	var economy = game.run
	economy.scrap = 6
	economy.workshop()
	check(hud.asking() and p.frozen,"Workshop holds movement during a decision")
	hud._pick(0)
	check(truck.armoured and economy.bars.visible and not p.frozen,"Armour is installed on Marge")
	check(not economy.fit("armour") and economy.scrap==3,"Duplicate armour does not charge twice")
	check(economy.fit("lamps") and economy.rack.visible and economy.scrap==0,"Second upgrade spends remaining scrap")
	truck.charge = 40.
	economy._interact("sled")
	hud._pick(1)
	check(truck.charge==25. and d.facts.has("beacon") and economy.taken,"Rescue beacon consumes battery once")
	economy._interact("sled")
	check(not hud.asking(),"Survey sled cannot be collected twice")
	truck.safe = false
	truck.hull = 100.
	truck.damage(10.)
	check(is_equal_approx(truck.hull,93.) and economy.scar_count>0,"Side armour reduces ten damage to seven and leaves a scar")
	truck.set_lights(true)
	truck.brownout = false
	truck.charge = 9.
	check(truck.powered_floods(),"Roof lights work on battery")
	truck.charge = 8.
	check(not truck.powered_floods() and truck.lights_on,"Low battery preserves the ordinary headlights")
	var button := InputEventJoypadButton.new()
	d.awaiting_horn = true
	for pair in [[JOY_BUTTON_RIGHT_STICK,1],[JOY_BUTTON_X,-1]]:
		button.pressed = true
		button.button_index = pair[0]
		d.answer = 0
		root.push_input(button.duplicate())
		check(d.answer==pair[1],"Last signal accepts controller button %d" % pair[0])
		button.pressed = false
		root.push_input(button.duplicate())
	d.awaiting_horn = false
	truck.set_lights(false)
	game.night._step(stilt,.32)
	check(game.night.footprints>initial_prints,"A planted Stilt foot leaves a track")
	var galley = game.crew.galley
	hud.clear_lines()
	game.crew._interact("coffee")
	galley._process(.8)
	check(galley.steam.visible and galley.boiling and not game.crew.mugs.visible,"Steam precedes coffee")
	game.crew._interact("coffee")
	check(galley.heat>.7,"A second press does not restart the boil")
	galley._process(2.4)
	check(game.crew.mugs.visible and not galley.boiling,"Brewed coffee appears once")
	galley._process(5.)
	check(not galley.steam.visible,"Steam fades after pouring")
	hud.clear_lines()
	d.beat = "to_end"
	truck.place_on_road(-1320.)
	p.frozen = false
	game.crew._listen(.02)
	check(game.keepsakes.listening>0. and game.crew.heard_below,"Biscuit turns toward the sound under Marge")
	game.crew._listen(1.)
	game.crew._listen(1.)
	check(game.crew.knock_delay<0.,"Underfloor knocks cannot loop")
	var operator = d._wren_radio
	operator.receiving = true
	for i in 40: operator.perform(.033,false,game.camera.global_position,Vector2.ZERO)
	var palm: Vector3 = operator.wrists[1].global_position
	var cup: Vector3 = operator.head.to_global(Vector3(.215,.104,.013))
	check(palm.distance_to(cup)<.15,"Wren reaches her headset during a signal")
	operator.receiving = false
	for i in 40: operator.perform(.033,false,game.camera.global_position,Vector2.ZERO)
	check(operator.listen_weight<.01 and operator.wrists[1].global_position.distance_to(cup)>.17,"Wren returns to tuning the radio")
	p.sit()
	p.frozen=false
	p.conversation_frame=null
	p.switch_view()
	var chase_xf = p._outside(.033)
	check(p.exterior and chase_xf.origin.distance_to(truck.position)>12.,"Exterior camera clears the rear deck")
	p._look(1.,-.1)
	check(p.orbit>.9,"Camera orbit responds to horizontal input")
	truck.speed=12.
	for i in 110: p._outside(.033)
	check(absf(p.orbit)<.02,"Moving truck centers the view after looking around")
	p.stand_from_seat()
	check(not p.exterior,"Leaving the wheel restores first person")
	p.frozen=true
	p.switch_view()
	check(not p.exterior,"Cutscenes cannot switch to chase view")
	truck.place_on_road(312.)
	truck._drive(.016)
	var paved = truck.grip
	truck.position.x+=11.
	truck._drive(.016)
	check(truck.grip<paved and truck.loose>.5,"Soft sand has lower grip than pavement")
	truck.place_on_road(-1250.)
	truck._drive(.016)
	check(truck.grip<paved and truck.snow_cover>.9,"Frozen road changes grip")
	var wake = game.wake
	wake._physics_process(.016)
	var old_marks = wake.written
	truck.position.z-=1.
	wake._physics_process(.016)
	check(wake.written==old_marks+2,"Both rear tires mark snow")
	truck.place_on_road(-1080.)
	wake._physics_process(.016)
	check(wake.written==old_marks+2,"Checkpoint jumps do not draw long tracks")
	check(wake.tracks.instance_count==216,"Tire track memory is bounded")
	var station = game.stop
	check(game.START_Z-station.Z==1500.,"The pump is 1.5 km from ignition")
	check(game.Route.FREIGHT_END_Z-d.WALLY_Z==725.,"The final freight car is 725 m from Wally")
	truck.place_on_road(station.Z)
	p.frozen = false
	p.step_outside()
	d.beat = "route"
	hud.clear_lines()
	p._place(station.to_global(Vector3(0,0,2.)))
	station._inside(.02)
	check(station.ringing and hud.current_who=="WEATHER","Entering the diner starts the forecast and ring")
	p._place(station.to_global(Vector3(0,0,8.)))
	station._inside(.02)
	check(d.facts.phone=="ignored" and not station.ringing,"Walking away ends the ring without answering")
	truck.fuel = 40.
	station._use("fuel_can")
	station._use("fuel_can")
	check(truck.fuel==70. and not station.model.can.visible,"Station fuel can only be collected once")
	hud.clear_lines()
	p.sit()
	pack.clear()
	truck.place_on_road(0.)
	d._start_chase()
	check(pack.alive()==5 and pack.buggies[2].get("rook",false),"Rook leads a five-car wave")
	var chief = pack.buggies[2]
	var loot = game.run.scrap
	var before_kills = d.facts.wrecked
	for i in 4: pack.harpoon_hit(chief.pos+Vector3.UP*.92)
	check(chief.state=="escape" and d.facts.rook=="fled" and pack.alive()==4,"Four hits make Rook break away")
	check(game.run.scrap==loot+1 and d.facts.wrecked==before_kills,"Rook drops salvage without a false wreck")
	pack.reinforce(2.)
	check(pack.alive()==5,"A fleeing captain releases his slot")
	hud.clear_lines()
	d.facts.phone="answered"
	d._flags.rook_intro=true
	truck.place_on_road(-180.)
	d._chase(.02)
	check(hud.current_who=="ROOK" and hud._line_text.text.contains("phone"),"Rook remembers the call")
	check(hud.voice_misses==0,"Station and captain voice takes resolve")
	# Walk out at Wally's, then board again. No duplicate dog and no stale outside coordinates.
	truck.place_on_road(470.)
	d.beat = "wally_near"
	d._flags.wally_stop = true
	p.step_outside()
	var cabin_pose: Transform3D = game.biscuit.transform
	var walk_from: Vector3 = p.global_position
	for dest in [truck.model.to_global(Vector3(3.7,0,8.5)),d._van.to_global(Vector3(3.34,0,-.7))]:
		for j in 80:
			p.global_position = walk_from.lerp(dest,(j+1)/80.)
			game.keepsakes._dog(.04)
		walk_from = dest
	for i in 48: game.keepsakes._dog(.04)
	check(game.keepsakes.outside and game.biscuit.get_parent()==game,"Biscuit leaves Marge at Wally's stop")
	check(game.biscuit.global_position.distance_to(d._van.get_node("Wally").global_position)<1.35,"Biscuit trots to the counter")
	p.step_inside()
	game.keepsakes._dog(.0)
	check(game.biscuit.get_parent()==truck.body and game.biscuit.position.is_equal_approx(cabin_pose.origin),"Biscuit returns to the same place on Marge")
	d.beat = "route"
	p.step_outside()
	game.keepsakes._dog(.02)
	check(not game.keepsakes.outside,"Biscuit stays inside at other stops")
	hud.active_line={"live":false}
	hud.speech.locate(game,"JUNE")
	check(hud.speech.low.cutoff_hz==3550. and hud.speech.high.cutoff_hz==330.,"June's cassette is band-limited")
	hud.active_line={"live":true}
	hud.speech.locate(game,"JUNE")
	check(hud.speech.low.cutoff_hz==2980. and hud.speech.high.cutoff_hz==420.,"The live signal uses the narrower band")
	hud.speech.locate(game,"DOT")
	check(hud.speech.low.cutoff_hz==18000. and not AudioServer.is_bus_effect_enabled(hud.speech.voice_bus,1),"Cab voice restores full range and bypasses overdrive")
	print("Play checks finished with ", failures, " failures")
	quit(int(failures>0))
