extends SceneTree
## --headless --fixed-fps 30 --script tools/car_deck_check.gd -- --test-home
var failures := 0
func _initialize():
	call_deferred("_go")

func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures += 1

func _go():
	var g = load("res://game/demo/demo.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var p = g.player
	var d = g.director
	var m = g.marge
	var b = g.book
	check(b.title and paused,"Title")
	b._new_game()
	check(p.mode==p.Mode.WORLD and not paused,"Workshop spawn")
	p.interacted.emit("quilt")
	check(d.facts.has("quilt") and not g.home.quilt.visible and g.story_props.packed_quilt.visible,"Quilt moves to the spare bunk")
	p.interacted.emit("canvas")
	check(g.home.stage==0,"Keys required")
	p.interacted.emit("keyring")
	check(g.hud.asking(),"Birthday gifts")
	g.hud._pick(1)
	check(d.facts.token==1 and g.story_props.pieces[1].visible,"Tugboat on dash")
	p.interacted.emit("canvas")
	await create_timer(2.6).timeout
	check(g.home.stage==3 and not g.home.get_node("Keys").visible,"Uncover truck")
	p.interacted.emit("board_cab")
	await create_timer(.6).timeout
	check(d.ignition=="tape" and p.frozen,"Start with June")
	d.turn_key()
	await create_timer(1.6).timeout
	check(g.home.gate.position.y>6. and d.ignition=="key","Shutter opens")
	d.turn_key()
	check(d.beat=="route" and not p.frozen,"Drive")
	var origin:Transform3D = g.camera.global_transform
	g.photo.toggle()
	check(paused and g.photo.active and not g.hud.visible,"Photo pause")
	g.camera.position += Vector3.UP
	g.photo.toggle()
	check(not paused and g.camera.global_transform.is_equal_approx(origin) and g.hud.visible,"Camera restored")
	m.place_on_road(g.START_Z-24.)
	await physics_frame
	await physics_frame
	check(g.home.stage==6,"Title on departure")
	var scrap:int = g.run.scrap
	for i in 6:
		var r = g.memories.roots[i]
		m.place_on_road(r.position.z)
		m.speed = 0.
		m.driver = "none"
		p.step_outside()
		await process_frame
		p.interacted.emit("aside%d"%i)
		if i in [1,5]:
			check(g.memories.below and g.memories.inside==i,"Coach entry %d"%i)
			p.interacted.emit("inside_find")
			p.interacted.emit("inside_find")
			p.interacted.emit("inside_exit")
			check(not g.memories.below and p.position.y<100.,"Coach return")
		elif i==2:
			check(g.memories.below,"Shelter entry")
			p.interacted.emit("wx_book")
			p.interacted.emit("wx_book")
			p.interacted.emit("wx_exit")
			check(not g.memories.below and p.position.y<100.,"Shelter return")
		else: p.interacted.emit("aside%d"%i)
		check(g.run.scrap==scrap+(i+1)*2,"One salvage per site %d"%i)
	check(g.memories.twin!=null and g.memories.twin.beams.visible,"The other Marge")
	check(str(d.facts.aside5).contains("tugboat"),"The engraving remembers your choice")
	check(g.story_props.weather.get_parent().visible and g.story_props.desk.visible,"Roadside fittings restored")
	m.camping = true
	g.yard._walkaround(.02)
	g.hud.clear_lines()
	p.interacted.emit("inspection")
	check(b.active and b.inspection,"Open physical inspection")
	b._dress(2)
	check(g.yard.trims[2].visible and not g.yard.trims[0].visible,"Reupholster")
	m.hull = 74.
	b._patch()
	check(m.hull==86.,"Hand patch")
	b.close()
	g.yard.fit(3)
	check(not g.yard.fitted.has(3),"Wren required")
	d.facts.wren = "stay"
	for i in 5: g.yard.fit(i)
	check(m.blade and m.low_range and g.yard.fitted.size()==5 and g.roadside.wren_watch,"Five modules")
	b.allow_save = true
	b.file = "user://test-deck-%s.dat"%OS.get_process_id()
	d.beat = "to_end"
	d.stilt_stage = "done"
	g.hud._lines.clear()
	for i in 400:
		if b.can_save(): break
		await process_frame
	b._write()
	var slot = b.read_slot()
	check(slot.get("fitted",[]).size()==5 and slot.facts.has("aside5"),"Save parts and discoveries")
	if not slot.is_empty():
		b.slot = slot
		g.yard.fitted.clear()
		m.blade = false
		d.facts.erase("aside5")
		b._continue()
		check(g.yard.fitted.size()==5 and m.blade and d.facts.has("aside5") and d.facts.trim==2,"Continue restores workshop and road notes")
	m.camping = false
	d.beat = "chase"
	g.pickers.clear()
	g.pickers.lead_wave(12.)
	var raid = g.pickers.raid
	var rider = g.pickers.buggies[0]
	rider.kind = 2
	raid.launch(rider,m)
	raid.advance(6.3,m)
	check(not raid.source.is_empty() and m.body.to_local(raid.rider.global_position).y<3.,"Rider descends into cabin")
	m.driver = "player"
	g.roadside.assignment = "watch"
	g.ways._physics_process(.016)
	check(raid.source.is_empty() and rider.limp>0.,"Dot defends hatch on watch")
	raid.launch(rider,m)
	raid.advance(6.3,m)
	p.mode = p.Mode.RIG
	g.camera.global_position = raid.rider.global_position
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_Q
	g.ways._unhandled_input(key)
	check(raid.source.is_empty(),"Cabin shove")
	var wave = g.pickers.buggies[2]
	g.pickers.weapon_mods.append("winch")
	var wheels:int = wave.wheels.size()
	g.pickers.harpoon_hit(wave.pos+Vector3.UP*.78+Vector3.RIGHT.rotated(Vector3.UP,wave.yaw))
	check(wave.wheels.size()==wheels-1 and wave.has("axle"),"Winch tears a wheel free")
	d.facts.bolt_gun = true
	g.yard._restyle()
	var count:int = g.gun._shots.size()
	g.gun._cooldown = 0.
	g.gun.fire(g.camera.global_transform)
	check(g.gun._shots.size()==count+2,"Captured barrel launches second bolt")
	d.beat = "frostwood"
	m.lights_on = false
	g.night.night = 1.
	g.hud.clear_lines()
	p.frozen = false
	g.story_props._road(3.)
	check(d.facts.get("tail_lights",false),"Darkness brings the other headlights")
	m.lights_on = true
	g.story_props._road(.1)
	check(g.story_props.lamps and not g.story_props.lamps.visible,"Headlights break the echo")
	if FileAccess.file_exists(b.file): DirAccess.remove_absolute(b.file)
	print("Car Deck checks finished with ",failures," failures")
	quit(failures)
