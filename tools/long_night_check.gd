extends SceneTree
## Run with --headless --fixed-fps 30 --script tools/long_night_check.gd -- --start=170
var errors := 0
func _initialize():
	call_deferred("_go")

func check(ok: bool,what: String):
	print("PASS " if ok else "FAIL ",what)
	if not ok: errors += 1

func _go():
	var g = load("res://game/demo/demo.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var d = g.director
	var m = g.marge
	var p = g.player
	var e = g.engine_life
	var pack = g.pickers
	var o = g.outriders
	d.beat = "route"
	m.place_on_road(3130.)
	g.run.distance = 240.
	g.crew.quiet = 8.
	g.crew._home(.24)
	check(g.crew.cook.visible and not g.dot_node.visible,"Dot leaves seat")
	g.crew._home(5.)
	check(g.crew.galley.boiling and g.crew.spoon.visible,"Dot at stove")
	m.driver = "dot"
	g.crew._home(.1)
	check(g.dot_node.visible and not g.crew.cook.visible,"Instant handover takes priority")
	m.driver = "player"
	d.facts.wren = "stay"
	g.crew.quiet = 8.
	g.crew._home(.1)
	check(d.facts.has("pennants"),"Wren settles in after invitation")
	g.hud.clear_lines()
	for i in 4: e._hit("FRONT")
	check(e.scars.size()==4 and e.leak==1.,"Front impacts damage cooling and glass")
	g.book.allow_save = true
	g.book.file = "user://cooling-test-%d.dat"%OS.get_process_id()
	m.camping = true
	g.book._write()
	var data = g.book.read_slot()
	check(data.get("engine_life",{}).get("scars",[]).size()==4,"Save keeps impact marks")
	DirAccess.remove_absolute(g.book.file)
	m.camping = false
	e.restore()
	check(e.marks.size()==4,"Rebuild marks")
	m.speed = 15.
	m.power = 1.
	for i in 620: e._physics_process(1./30.)
	check(e.hot and m.heat_limit<1. and e.steam.emitting,"Hot engine vents steam and limits power")
	m.speed = 0.
	for i in 179: e._physics_process(1./30.)
	check(not e.hot and m.heat_limit==1.,"Stopping cools the block")
	e.flush()
	check(e.leak==0.,"Radiator service seals leaks")
	m.snow_cover = 1.
	e.idle_camp = 12.
	e.restart()
	check(e.cold>0.,"Cold starter after snow camp")
	d.beat = "chase"
	pack.lead_wave(30.)
	var shooter := {}
	var garage := {}
	for b in pack.buggies:
		if b.get("job")=="shooter": shooter = b
		if b.get("job")=="mechanic": garage = b
	check(not shooter.is_empty() and not garage.is_empty(),"Two forward specialists")
	shooter.pos = m.position+m.right()*-5.
	garage.pos = m.position+m.right()*5.
	o.cooldown = 0.
	o._aim(.01)
	check(not o.sniper.is_empty(),"Rifle telegraph")
	o._aim(.88)
	m.position += m.right()*3.
	o._aim(.84)
	check(not m.broken.has("mirror0"),"Swerve dodges shot")
	o.cooldown = 0.
	o._aim(.01)
	o._aim(.96)
	o._aim(.7)
	check(m.broken.has("mirror0"),"Standing still risks mirror")
	shooter.hp = 2
	garage.pos = shooter.pos+m.forward()*4.
	o._service(.1)
	o._service(2.4)
	check(shooter.hp==3 and o.repairs==1,"Mechanic restores one point")
	p.climb_to_roof()
	p.rung = 0.
	g.camera.global_position = m.body.to_global(Vector3(0,5.6,2.))
	garage.pos = m.position+m.right()*3.4
	garage.node.position = garage.pos
	check(not o._nearest().is_empty(),"Boarding range from roof")
	o._board(garage)
	o._transfer(.61)
	check(p.frozen and p.raid_weight==1.,"Land on moving cage")
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_E
	o._input(key)
	o._transfer(.6)
	check(not p.frozen and garage.disarmed and garage.engine and garage.limp>5. and p.raid_weight==0.,"Cut and return to Marge")
	o._board(shooter)
	o._transfer(.61)
	o._transfer(2.9)
	o._transfer(.6)
	check(not o.raiding and not p.frozen and not shooter.engine,"Miss window and jump back")
	o._board(shooter)
	d.beat = "crossing"
	o._transfer(.1)
	check(not p.frozen and not o.raiding,"Seam cancels leap safely")
	d.beat = "frostwood"
	m.place_on_road(-1204.)
	g.woods.bend = .32
	m.set_lights(true)
	g.woods._physics_process(.5)
	check(is_equal_approx(g.woods.bend,.32),"Beam arrests the lean")
	m.set_lights(false)
	g.woods._physics_process(1.)
	var eyes: Vector3 = g.woods.pivot.get_child(1).global_transform*Vector3(0,7.33,-.64)
	check(g.woods.bend>.9 and eyes.distance_to(g.woods.anchor)<5.,"Eyes reach window height at roadside")
	check(ResourceLoader.exists("res://assets/voices/june_84.wav"),"Final radio pickup resolves")
	print("Long Night checks finished with ",errors," failures")
	quit(errors)
