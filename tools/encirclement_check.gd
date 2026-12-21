extends SceneTree
## Exercise actual steering, solid obstacles and ram timing without player input.
var strikes := {}
var blocks := 0
var last_hit := -600
var tick := 0
var warning := -1000
var valid := true

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = preload("res://game/demo/demo.tscn").instantiate()
	root.add_child(game)
	var truck = game.marge
	var pack = game.pickers
	truck.place_on_road(20.)
	truck.driver = "dot"
	truck.autopilot_speed = 12.
	truck.speed = 12.
	truck.safe = false
	pack.lead_wave(72.)
	pack.roadblock.connect(func(_at,_yaw): blocks += 1)
	pack.winding_up.connect(func(_car):
		warning = tick
		print("Windup ",tick/60.," ",pack.threat.zone))
	pack.hull_strike.connect(func(zone):
		valid = valid and tick-warning>=70 and tick-last_hit>120
		strikes[zone] = true
		last_hit = tick
		print("Impact ",tick/60.," ",zone))
	for i in 4200:
		tick = i
		truck._physics_process(1./60.)
		pack._physics_process(1./60.)
		pack.reinforce(1./60.)
		game.breakables._physics_process(1./60.)
		if truck.position.z < game.director.Seam.boundary()+192.: break
	print("Blockades ",blocks)
	valid = valid and blocks==1
	print("Hit zones ",strikes," | hull ",truck.hull," | time ",tick/60.)
	valid = valid and strikes.size()==4 and truck.hull>0.
	pack.recall()
	for i in 360: pack._physics_process(1./60.)
	valid = valid and pack.threat.is_empty() and pack.raid.source.is_empty()
	pack.clear()
	truck.place_on_road(20.)
	pack.lead_wave(4.)
	var b = pack.buggies[3]
	b.state = "ram"
	b.ram = 3.
	b.zone = "LEFT"
	pack.threat = b
	game.hud.track_ram(b,game.camera)
	valid = valid and game.hud.warning.visible
	pack.harpoon_hit(b.pos+Vector3.UP*.78+Vector3.RIGHT.rotated(Vector3.UP,b.yaw))
	game.hud.track_ram(b,game.camera)
	valid = valid and not game.hud.warning.visible and b.limp>0.
	pack.harpoon_hit(b.pos+Vector3.UP*2.45+Vector3.RIGHT.rotated(Vector3.UP,b.yaw))
	valid = valid and b.get("disarmed",false)
	game.run.scrap = 12
	valid = valid and not game.run.fit("twin")
	for mod in game.run.MODS:
		valid = valid and game.run.fit(mod) and not game.run.fit(mod)
	var other = pack.buggies[1]
	pack.harpoon_hit(b.pos+Vector3.UP)
	pack.harpoon_hit(other.pos+Vector3.UP)
	pack._pull(.016)
	valid = valid and pack.twin_target==b and pack.tethered==other and other.limp>0. and pack.cable.visible and game.run.scrap==0
	pack.disengage()
	valid = valid and not pack.cable.visible and pack.tethered.is_empty()
	print("Encirclement check ", "PASS" if valid else "FAIL")
	quit(0 if valid else 1)
