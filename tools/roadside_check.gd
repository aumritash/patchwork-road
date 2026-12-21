extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ",what)
	if not ok: failures += 1

func run() -> void:
	var game = preload("res://game/demo/demo.tscn").instantiate()
	root.add_child(game)
	var truck = game.marge
	var p = game.player
	var stop = game.roadside
	if OS.get_cmdline_user_args().has("--camp-preview"):
		check(truck.camping and stop.camp.visible,"Camp preview boots parked")
		stop.pack_up()
	game.director.set_physics_process(false)
	game.director.beat = "pre_chase"
	game.director.ignition = ""
	p.frozen = false
	p.sit()
	truck.safe = false
	truck.place_on_road(170.)
	await process_frame
	await process_frame
	var coach = truck.body.get_node("Coach")
	coach.dirt = .52
	Input.action_press("wipe")
	coach._process(.03)
	Input.action_release("wipe")
	check(coach.phase>0.,"Dry weather manual sweep")
	await process_frame
	await process_frame
	for i in 95: coach._process(1./60.)
	check(coach.dirt<.15 and coach.phase==0.,"Blades clean and park")
	for id in ["key","horn","shift","warm","brace","light"]:
		game.driver_life.reach(id,.5)
		game.driver_life._process(.24)
		check(truck.hands.get_child(1).get_child(0).transform.is_finite(),"Hand pose "+id)
		game.driver_life._process(.32)
	truck.speed = 4.
	stop.toggle_camp()
	check(not truck.camping,"Cannot camp while moving")
	truck.speed = 0.
	stop.toggle_camp()
	check(truck.camping and stop.camp.visible and game.crew.galley.boiling,"Park, set out table and brew")
	p.interacted.emit("leave_seat")
	p.interacted.emit("door_out")
	await process_frame
	await process_frame
	check(game.keepsakes.outside,"Dog joins camp")
	p.interacted.emit("camp_tools")
	check(game.hud.asking(),"Crew menu")
	game.hud._pick(1)
	check(stop.assignment=="repair" and not p.frozen,"Mechanic duty")
	p.interacted.emit("paint")
	game.hud._pick(0)
	check(stop.panels.albedo_color==Color("c45332") and not p.frozen,"Cab repaint")
	p.interacted.emit("camp_seat")
	check(p.resting,"Sit at camp")
	stop.toggle_camp()
	check(not p.resting and not truck.camping and not p.interactables.has(stop.bench),"Pack up and remove interaction")
	game.director.beat = "chase"
	stop.toggle_camp()
	check(not truck.camping,"No camp mid-chase")
	truck.set_lights(true)
	for id in stop.PARTS:
		stop.break_part(id)
		var target: Vector3 = stop.damage[id].global_position
		var offset := Vector3.RIGHT*signf(stop.PARTS[id][0].x)
		if id.begins_with("lamp"): offset = Vector3.FORWARD
		if id=="gun": offset = Vector3.BACK
		var foot: Vector3 = target+offset.rotated(Vector3.UP,truck.yaw)*1.55
		foot.y = stop.Ground.height(foot.x,foot.z)
		p._place(foot)
		var ray: Vector3 = (target-(foot+Vector3.UP*p.EYE)).normalized()
		p.yaw = atan2(-ray.x,-ray.z)
		p.pitch = asin(ray.y)
		await physics_frame
		await process_frame
		await process_frame
		p._pick_focus()
		check(p.focus.get("id","")=="fix_"+id,"Reach "+id+" on foot")
		if id.begins_with("lamp"): check(truck.headlights[0].visible!=truck.headlights[1].visible,"Single lamp outage")
		p.interacted.emit("fix_"+id)
		stop._fix(.8)
		check(not truck.broken.has(id) and not stop.damage[id].visible,"Repair "+id)
	print("Roadside checks finished with ",failures," failures")
	quit(0 if failures==0 else 1)
