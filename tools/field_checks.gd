extends SceneTree
var errors := 0
func _initialize():
	call_deferred("_go")

func check(ok: bool,what: String):
	print("PASS " if ok else "FAIL ",what)
	if not ok: errors += 1

func _go():
	var scene = load("res://game/demo/demo.tscn")
	var g = scene.instantiate()
	root.add_child(g)
	await process_frame
	var file := "user://field-test-%d.dat"%OS.get_process_id()
	var b = g.book
	b.allow_save = true
	b.file = file
	g.director.beat = "route"
	g.marge.fuel = 55.
	g.marge.charge = 80.
	for i in 3:
		g.ways._use("mile%d"%i)
		g.hud._pick(0)
	check(g.run.scrap==2 and g.marge.fuel==66 and g.marge.charge==68,"Supply and rescue costs")
	g.ways._use("mile0")
	check(g.run.scrap==2,"No duplicate salvage")
	b.craft(false)
	b.craft(true)
	check(g.ways.smoke==1 and g.ways.mines==0 and g.run.scrap==1,"Crafting cannot overspend")
	g.ways._use("bonnet")
	g.hud._pick(0)
	check(g.marge.charge==100 and g.run.scrap==0,"Battery service")
	g.run.scrap = 7
	g.marge.hull = 55.
	g.ways._use("bonnet")
	g.hud._pick(1)
	check(g.marge.hull==75 and g.run.scrap==5,"Radiator service")
	b.craft(true)
	g.run.fit("armour")
	g.roadside.break_part("tyre")
	g.ways.stencil(" Dust Atlas ")
	g.roadside.assignment = "watch"
	g.director.facts.wren = "stay"
	g.run.wren_tuned = true
	g.hud.clear_lines()
	g.roadside.toggle_camp()
	check(b.can_save(),"Quiet camp save allowed")
	var cut:Vector3 = g.marge.position+Vector3(1.,0.,-11.)
	g.impacts.soil.dig(cut,2.2,.44)
	g.impacts.truck_skin.strike(g.marge.body.to_global(Vector3(-1.32,1.8,-3.)),13.)
	var stops = g.impacts.buildings
	var gate = g.inspection.booth
	stops.shoot(gate.to_global(Vector3(0,1.,5)),gate.to_global(Vector3(0,1.,-4)))
	var lost:int = stops.lost.size()
	g.hud.clear_lines()
	b._write()
	g.run.scrap = 2
	b._write()
	var data = b.read_slot()
	check(data.get("run",{}).get("scrap")==2,"Replace camp save")
	root.remove_child(g)
	g.free()
	g = scene.instantiate()
	root.add_child(g)
	b = g.book
	b.slot = data
	b._continue()
	check(g.impacts.truck_skin.history.size()==1 and g.impacts.truck_skin.changed>0,"Restore permanent dents")
	check(g.impacts.buildings.lost.size()==lost and lost>0,"Restore breached gatehouse")
	check(preload("res://game/demo/ground.gd").offset(cut.x,cut.z)<-.4,"Restore crater")
	check(g.ways.plates[0].text=="DUST ATLAS","Restore lettering")
	check(g.run.scrap==2 and g.marge.armoured and g.marge.broken.has("tyre") and g.marge.hull==75,"Restore truck")
	check(g.director._wren_radio.visible and g.pickers.lookout and g.director.facts.fan,"Restore crew")
	check(g.ways.found.size()==3 and g.ways.mines==1,"Restore field kit")
	check(not b.can_save(),"Driving save blocked")
	DirAccess.remove_absolute(file)
	g.director.beat = "chase"
	g.pickers.spawn_wave(2,14.)
	var raid = g.pickers.raid
	var enemy = g.pickers.buggies[0]
	enemy.kind = 2
	raid.launch(enemy,g.marge)
	raid.advance(.8,g.marge)
	g.ways._physics_process(.01)
	check(raid.source.is_empty() and not g.director.facts.spotter,"Spotter fires once")
	raid.launch(enemy,g.marge)
	raid.advance(3.8,g.marge)
	check(not raid.source.is_empty() and raid.rider.visible,"Boarder reaches roof")
	g.player.mode = g.player.Mode.RIG
	g.camera.global_position = raid.rider.global_position
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_Q
	g.ways._unhandled_input(key)
	check(raid.source.is_empty(),"Roof shove")
	key.physical_keycode = KEY_G
	g.ways._unhandled_input(key)
	check(g.pickers.disarray>0. and g.ways.smoke==0,"Smoke breaks formation")
	key.physical_keycode = KEY_X
	g.ways._unhandled_input(key)
	if g.ways.charges.size()>0: enemy.pos = g.ways.charges[0].position
	g.ways._physics_process(.01)
	check(enemy.state=="wreck" and g.ways.charges.is_empty(),"Mine wrecks buggy once")
	var wreck:RigidBody3D = enemy.wreck_body
	check(wreck.angular_velocity.length()>.2 and wreck.get_child_count()>=3,"Mine transfers cage to a compound body")
	var lowest := 1.
	var peak := 0.
	for frame in 100:
		await physics_frame
		peak = maxf(peak,wreck.position.y)
		lowest = minf(lowest,enemy.node.global_basis.y.y)
	print("Cage up ",lowest," peak ",peak)
	check(peak<6. and peak>1.45,"Bounded launch height")
	check(lowest<-.7,"Mine rolls wreck onto cage")
	g.ways.found.clear()
	g.player.frozen = false
	g.director.beat = "route"
	for i in 3:
		g.ways._use("mile%d"%i)
		g.hud._pick(1)
	check(g.run.scrap==10 and not g.director.facts.fan,"Salvage alternatives")
	print("Field checks finished with ",errors," failures")
	quit(errors)
