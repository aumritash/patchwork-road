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
	p.interacted.emit("leave_seat")
	p.interacted.emit("door_out")
	p.yaw = 1.4
	p.pitch = .7
	p.interacted.emit("door_in")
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
	var night = game.night
	var sentinel = night.stilts[3]
	night.night = 1.
	truck.place_on_road(-385.)
	truck.set_lights(false)
	sentinel.wait = 0.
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
	print("Play checks finished with ", failures, " failures")
	quit(int(failures>0))
