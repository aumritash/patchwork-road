extends Node3D
## The playable demo: Route Nine, from the dunes past Port Nowhere and through
## the Ribs to the Kettle crossing, then into Frostwood as night comes down.
##
## This node builds the world from the same code as the marketing scene, then
## adds what makes it a game: Old Marge you can drive (marge.gd), you in first
## person (player.gd), the cabin you walk around in while she moves
## (cabin_proxy.gd), the HUD, and the story (director.gd).
##
## User args (after `--`):
##   --start=Z     start with Marge on the road at Z (the Seam is at about -890)
##   --bot=NAME    play by itself (bot.gd) and save captures to out/demo/

const Stage := preload("res://game/world/stage.gd")
const Seam := preload("res://game/world/seam.gd")
const Route := preload("res://game/world/route.gd")
const Solids := preload("res://game/world/solids.gd")
const TerrainBuilder := preload("res://game/world/terrain_builder.gd")
const Props := preload("res://game/world/props.gd")
const Threats := preload("res://game/world/threats.gd")
const MeshKit := preload("res://game/world/mesh_kit.gd")
const RigBuilder := preload("res://game/vehicle/rig_builder.gd")
const Controls := preload("res://game/demo/controls.gd")
const Ground := preload("res://game/demo/ground.gd")
const SolidGrid := preload("res://game/demo/solid_grid.gd")
const Proxy := preload("res://game/demo/cabin_proxy.gd")
const MargeScript := preload("res://game/demo/marge.gd")
const PlayerScript := preload("res://game/demo/player.gd")
const HudScript := preload("res://game/demo/hud.gd")
const BotScript := preload("res://game/demo/bot.gd")
const PickerScript := preload("res://game/demo/pickers.gd")
const HarpoonGun := preload("res://game/demo/harpoon_gun.gd")
const NightScript := preload("res://game/demo/night.gd")
const Director := preload("res://game/demo/director.gd")

## Where the demo starts: on Route Nine, well north of Port Nowhere.
const START_Z := Route.LAST_STOP_Z + 1500.
const ROAD_START := START_Z+60.
## How far from the road solid things get colliders for walking (metres).
const COLLIDER_REACH := 140.0

var marge: MargeScript
var player: PlayerScript
var camera: Camera3D
var hud: HudScript
var sun: DirectionalLight3D
var post: MeshInstance3D
var sand: CPUParticles3D
var snow: CPUParticles3D
var solids: SolidGrid
var dot_node: Node3D
var biscuit: Node3D
var dust: CPUParticles3D
var pickers: PickerScript
var gun: HarpoonGun
var night: NightScript
var director: Director

var _ground_tile: StaticBody3D
var _tile_center := Vector3(INF, 0.0, INF)
var impacts := preload("res://game/demo/impact_world.gd").new()
var breakables := preload("res://game/demo/breakables.gd").new()
var spur := preload("res://game/demo/spur.gd").new()
var crew := preload("res://game/demo/crew_life.gd").new()
var inspection := preload("res://game/demo/checkpoint.gd").new()
var sound := preload("res://game/demo/soundscape.gd").new()
var keepsakes := preload("res://game/demo/keepsakes.gd").new()
var run := preload("res://game/demo/journey.gd").new()
var stop := preload("res://game/demo/last_stop.gd").new()
var wake := preload("res://game/demo/road_wake.gd").new()
var driver_life := preload("res://game/demo/driver_life.gd").new()
var woods := preload("res://game/demo/long_night.gd").new()
var outriders := preload("res://game/demo/outriders.gd").new()
var walker := preload("res://game/demo/traveller.gd").new()
var engine_life := preload("res://game/demo/engine_life.gd").new()
var yard := preload("res://game/demo/yard_parts.gd").new()
var photo := preload("res://game/demo/road_camera.gd").new()
var memories := preload("res://game/demo/road_memories.gd").new()
var story_props := preload("res://game/demo/home_story.gd").new()
var home := preload("res://game/demo/car_deck.gd").new()
var book := preload("res://game/demo/field_book.gd").new()
var show_title := false
var ways := preload("res://game/demo/waystations.gd").new()
var roadside := preload("res://game/demo/roadside.gd").new()
var manual_mirror := false
var mirror := SubViewport.new()
var rear := Camera3D.new()
var glass := TextureRect.new()
var _paused := false


func _ready() -> void:
	Controls.setup()
	# UI scales with the window; the 3D view fills it.
	var win := get_tree().root
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i(1920, 1080)
	get_tree().physics_interpolation = true

	Seam.extra = Seam.EXTRA_ROAD
	Stage.set_globals()
	sun = Stage.build_environment(self)
	Solids.clear()
	preload("res://game/demo/ground.gd").reset()
	add_child(TerrainBuilder.build_terrain())
	add_child(TerrainBuilder.build_road(ROAD_START + 405.0))
	add_child(Props.build_all())
	add_child(preload("res://game/demo/sunbleach.gd").build())
	add_child(Threats.build_set(false))
	var van := preload("res://game/demo/demo_props.gd").wally_van(Director.WALLY_Z)
	add_child(spur)
	add_child(inspection)
	add_child(preload("res://game/demo/approach.gd").build())
	solids = SolidGrid.new(Solids.circles)
	_build_colliders()
	add_child(Proxy.build())
	_ground_tile = _make_ground_tile()
	add_child(_ground_tile)

	marge = MargeScript.new()
	marge.name = "Marge"
	marge.solids = solids
	add_child(marge)
	var start_z := START_Z
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--start="):
			start_z = float(a.get_slice("=", 1))
	marge.place_on_road(start_z)
	marge.crashed.connect(_on_crash)
	_dress_cabin()

	camera = Camera3D.new()
	camera.near = 0.05
	camera.far = 4000.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.make_current()
	post = Stage.make_post(sun)
	camera.add_child(post)
	snow = Props.make_snow()
	snow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(snow)
	sand = Props.make_snow()
	sand.name = "RisingSand"
	sand.amount = 1250
	sand.emission_box_extents = Vector3(13.,1.1,13.)
	sand.gravity = Vector3(1.2,1.8,0.)
	sand.initial_velocity_min = 1.2
	sand.initial_velocity_max = 2.4
	sand.scale_amount_max = .65
	sand.scale_amount_min = .18
	sand.lifetime = 2.3
	sand.preprocess = 0.
	sand.emitting = false
	var grain := _mat(sand)
	grain.set_shader_parameter("sand",true)
	grain.set_shader_parameter("flake_colour",Color("edab55"))
	add_child(sand)
	dust = Threats.make_puffs(Threats.DUST, .84, 1.22, .88, 32)
	dust.layers = 2
	rear.set_cull_mask_value(2,false)
	dust.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(dust)

	player = PlayerScript.new()
	player.name = "Player"
	player.marge = marge
	player.camera = camera
	add_child(player)
	player.interactables = _interactables()
	player.interacted.connect(_on_interact)
	player.sit()
	_show_crew()

	hud = HudScript.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.pause_toggled.connect(_on_pause)
	_build_mirror()

	pickers = PickerScript.new()
	pickers.name = "Pickers"
	pickers.marge = marge
	pickers.solids = solids
	add_child(pickers)
	gun = HarpoonGun.new()
	gun.name = "HarpoonGun"
	gun.marge = marge
	gun.pickers = pickers
	add_child(gun)
	night = NightScript.new()
	night.name = "Night"
	night.sun = sun
	night.env = (get_node("WorldEnvironment") as WorldEnvironment).environment
	night.post = _mat(post)
	add_child(night)
	night.setup(marge)
	director = Director.new()
	director.name = "Director"
	director.marge = marge
	director.player = player
	director.hud = hud
	director.pickers = pickers
	director.night = night
	add_child(director)

	var bot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot="):
			bot = a.get_slice("=", 1)
	if bot != "":
		var b: Node = BotScript.new()
		b.set("demo", self)
		b.set("plan", bot)
		add_child(b)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# After the bot, so a bot plan's first frame already sees the story set up.
	director.cold_start = (start_z == START_Z and bot=="") or bot=="ignition"
	show_title = OS.get_cmdline_user_args().has("--test-home") or director.cold_start and bot=="" and DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().has("--dot-audition")
	director.setup(self,van)
	add_child(sound)
	sound.setup(self)
	add_child(impacts)
	impacts.setup(self)
	add_child(breakables)
	breakables.setup(self)
	gun.breakables = breakables
	marge.body.add_child(keepsakes)
	keepsakes.setup(self)
	add_child(crew)
	crew.setup(self)
	var coach := preload("res://game/demo/coach.gd").new()
	coach.name = "Coach"
	marge.body.add_child(coach)
	coach.setup(self)
	add_child(run)
	run.setup(self)
	add_child(wake)
	wake.setup(marge)
	add_child(stop)
	stop.setup(self)
	marge.body.add_child(driver_life)
	driver_life.setup(self)
	add_child(roadside)
	roadside.setup(self)
	add_child(ways)
	ways.setup(self)
	engine_life.setup(self)
	yard.setup(self)
	add_child(woods)
	woods.setup(self)
	add_child(walker)
	walker.setup(self)
	add_child(outriders)
	outriders.setup(self)
	pickers.specialist.connect(outriders.outfit)
	add_child(book)
	book.setup(self,show_title)
	add_child(memories)
	memories.setup(self)
	add_child(story_props)
	story_props.setup(self)
	add_child(home)
	add_child(photo)
	photo.setup(self)
	if OS.get_cmdline_user_args().has("--combat-preview") and not show_title:
		ways.mines = 3
		ways.smoke = 3
		book.allow_save = false
		gun.improved = true
		director.spare = false
		director.facts.spring = "fast"
	gun.fired.connect(player.kick)
	gun.hit.connect(func(): hud.hit_left = 0.23)
	pickers.hull_strike.connect(func(zone):
		if hud._hint_key!="component" or hud._hint_left<=0.: hud.hint("Hull hit   /   "+zone,1.2))
	if OS.get_cmdline_user_args().has("--camp-preview"):
		player.sit()
		_show_crew()
		roadside.toggle_camp()
	elif not director.cold_start: _controls_hint()


func _exit_tree() -> void:
	Seam.extra = 0.


func _build_mirror() -> void:
	mirror.size = Vector2i(432,150)
	mirror.positional_shadow_atlas_size = 0
	rear.far = 180.
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(mirror)
	rear.fov = 39
	rear.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mirror.add_child(rear)
	rear.make_current()
	glass.texture = mirror.get_texture()
	glass.flip_h = true
	glass.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	glass.position = Vector2(-470,30)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.get_child(0).add_child(glass)
	var rim := ReferenceRect.new()
	rim.editor_only = false
	rim.border_width = 8
	rim.border_color = Color("291e24")
	rim.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.add_child(rim)


func _controls_hint() -> void:
	await get_tree().create_timer(.7 if director.cold_start else 4.0, false).timeout
	if director.beat not in ["route","intro"] or player.mode != PlayerScript.Mode.SEAT:
		return
	hud.hint("RT  Drive     LT  Brake     Left stick  Steer     X  Let Dot drive     D-pad left  Camera" if hud.pad else "W  Drive     S  Brake     A / D  Steer     E  Let Dot drive     C  Camera", 9.0)


func _process(_delta: float) -> void:
	var body_xf: Transform3D = marge.body.get_global_transform_interpolated()
	var past := Seam.d(marge.position.x,marge.position.z)
	var rim := smoothstep(-3.,26.,past)*(1.-smoothstep(40.,170.,past))
	_mat(post).set_shader_parameter("ice_rim",rim if player.mode==PlayerScript.Mode.SEAT and not player.exterior else 0.)
	for m: ShaderMaterial in [_mat(post), _mat(snow), _mat(sand)]:
		m.set_shader_parameter("home_inv", body_xf.affine_inverse())
		m.set_shader_parameter("home_on", 1.0)
	_mat(post).set_shader_parameter("enclosed",memories.below)
	snow.visible = not memories.below
	snow.global_position = camera.global_position - camera.global_transform.basis.z * 24.0
	sand.emitting = director.beat=="chase" and (marge.position.z < Seam.boundary()+64. or run.storm>.28)
	sand.global_position = marge.position+marge.forward()*17.
	dust.global_position = marge.model.global_transform * Vector3(0.0, 0.4, 7.4)
	dust.emitting = absf(marge.speed) > 3.0
	var mat: StandardMaterial3D = (dust.mesh as SphereMesh).material
	mat.albedo_color = Color("e8eef8") if Seam.d(marge.position.x, marge.position.z) > 0.0 else Threats.DUST
	var seated := player.mode == PlayerScript.Mode.SEAT
	hud.stop_guide(seated and director.beat == "wally_near" and not player.frozen,
		marge.position.z - Director.WALLY_Z, marge.speed,
		marge.position.distance_to(director._van.global_position) < 32.0 and absf(marge.speed) < .6)
	hud.track_ram(pickers.threat if not player.frozen else {},camera)
	hud.reload_fraction = maxf(gun._cooldown,0.0) / gun.reload_time()
	if seated and not player.frozen and Input.is_action_just_pressed("mirror"): manual_mirror = not manual_mirror
	glass.visible = seated and not player.frozen and (manual_mirror or (not player.exterior and director.beat in ["chase","crossing"]))
	if glass.visible and Engine.get_process_frames()%[3,2,1][hud.menu.quality]==0:
		mirror.render_target_update_mode = SubViewport.UPDATE_ONCE
	if glass.visible:
		rear.global_transform = (body_xf * Transform3D(Basis(Vector3.UP,PI) * Basis(Vector3.RIGHT,-.15), Vector3(0,3.9,7.4))).orthonormalized()
	var in_woods := director.beat in ["frostwood","to_end"]
	hud.show_stilts(in_woods and night.encounter_active() and director.stilt_stage in ["asked","noticed","done"] and not player.frozen, marge.lights_on, director.fault, marge.brownout, night.frozen_count)
	if director.ignition != "":
		hud.show_gauges(false)
		hud.set_aim("")
		hud.prompt("[E]  Play June's tape" if director.ignition == "tape" else "[E]  Start Marge")
		return
	if director.awaiting_horn:
		hud.prompt("[R3] Sound the horn     [X] Stay silent" if hud.pad else "[H] Sound the horn     [E] Stay silent")
		return
	if player.frozen or (director.beat == "intro" and seated):
		hud.prompt("")
		hud.set_aim("")
		hud.show_gauges(false)
		return
	hud.show_gauges((seated and player.exterior) or player.mode == PlayerScript.Mode.TURRET)
	hud.set_gauges(marge.speed, marge.hull, marge.lights_on,director.fault,marge.brownout)
	hud.set_aim("reticle" if player.mode == PlayerScript.Mode.TURRET else ("" if seated else "dot"))
	if player.resting:
		hud.set_aim("")
		hud.prompt("[E] Stand up")
		return
	var f: Dictionary = player.focus
	if f.get("id","") != "dispatch":
		hud.dispatch.hide()
	elif hud.dispatch.visible:
		hud.set_aim("")
		hud.prompt("")
		return
	if not f.is_empty():
		var action := String(f["prompt"])
		if f.id == "door_out" and absf(marge.speed) > .5:
			action = "Ask Dot to pull over" if marge.driver == "dot" and marge.autopilot_speed > 0 else "Stopping…"
		if f.id == "bench":
			action = "Replace light fuse" if director.fault else ("Workbench   /   %d scrap" % run.scrap if gun.improved else "Upgrade harpoon   /   Faster reload")
		hud.prompt("[E]  " + action)
	else:
		hud.prompt("[E] Stand up   /   "+roadside.camp_key()+(" Pack up" if marge.camping else " Camp") if seated and not player.exterior and absf(marge.speed)<0.5 else "")


func _physics_process(_delta: float) -> void:
	if player.mode == PlayerScript.Mode.WORLD:
		_follow_ground_tile()
	if player.mode == PlayerScript.Mode.TURRET and not player.frozen and Input.is_action_pressed("fire") and gun.ready_to_fire():
		player.sync_launcher()
		gun.fire(player.view_transform())


func _unhandled_input(event: InputEvent) -> void:
	if director.ignition != "" and event.is_action_pressed("interact"):
		director.turn_key()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("lights") and director.beat!="end":
		marge.set_lights(not marge.lights_on)
	elif event.is_action_pressed("camp") and not hud.asking() and not player.frozen:
		roadside.toggle_camp()
	elif event.is_action_pressed("advance") and hud.talking():
		hud.skip_line()
	elif event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _paused and not hud.asking():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_pause(paused: bool) -> void:
	_paused = paused


## Things you can use. Positions are in Marge's frame for "rig" ones.
func _interactables() -> Array[Dictionary]:
	var roof: float = Proxy.ROOF
	return [
		{"id":"dispatch","frame":"world","pos":inspection.patrol.to_global(Vector3(1.12,1.38,-1.35)),"radius":.63,"prompt":"Read the night shift log","reach":2.15,"modes":["WORLD"]},
		{"id":"marks","frame":"rig","pos":Vector3(1.14,2.78,4.12),"prompt":"Read June's pencil marks","reach":1.85,"modes":["RIG"]},
		{"id":"bench","frame":"rig","pos":Vector3(.58,2.42,.36),"prompt":"Fit return spring","reach":1.8,"modes":["RIG"]},
		{"id":"radio","frame":"rig","pos":Vector3(-.84,2.72,-1.98),"prompt":"Replay tapes","reach":1.7,"modes":["RIG"]},
		{"id": "seat", "radius":.72, "frame": "rig", "pos": Vector3(-0.55, 2.4, -3.2), "prompt": "Take the wheel", "reach": 2.0, "modes": ["RIG"]},
		{"id": "ladder", "radius":.63, "frame": "rig", "pos": Vector3(-0.75, 2.7, 0.38), "prompt": "Climb to the roof", "reach": 1.9, "modes": ["RIG"]},
		{"id": "hatch", "frame": "rig", "pos": Vector3(-0.75, roof + 0.05, 0.7), "prompt": "Climb down", "reach": 2.3, "modes": ["RIG"]},
		{"id": "turret", "frame": "rig", "pos": Vector3(0.0, roof + 1.12, 3.25), "prompt": "Man June's harpoon gun", "reach": 3.0, "modes": ["RIG"]},
		{"id": "door_out", "radius":.72, "frame": "rig", "pos": Vector3(-0.07, 2.5, 6.75), "prompt": "Step outside", "reach": 1.8, "modes": ["RIG"]},
		{"id": "door_in", "radius":.82, "frame": "rig", "pos": Vector3(-0.07, 2.2, 6.95), "prompt": "Climb aboard", "reach": 2.6, "modes": ["WORLD"]},
	]


func _on_interact(id: String) -> void:
	match id:
		"dispatch":
			hud.dispatch.visible = not hud.dispatch.visible
			director.facts["dispatch"] = "read"
		"seat":
			player.sit()
		"leave_seat":
			player.stand_from_seat()
			if marge.speed > 1.5:
				marge.driver = "dot"
				marge.autopilot_speed = maxf(marge.speed, 10.0)
				hud.reaction("DOT", "Got her. Go on.")
			else:
				marge.driver = "none"
		"ladder":
			player.climb_to_roof()
		"hatch":
			player.climb_down()
			hud.hint("",0.0)
		"turret":
			player.man_turret()
			hud.hint("Click to fire   ·   [E] Leave gun", 5.0)
		"leave_turret":
			player.leave_turret()
			hud.hint("",0.0)
		"door_out":
			if absf(marge.speed) > .5 or (marge.driver == "dot" and marge.autopilot_speed > 0):
				if marge.driver == "dot":
					marge.autopilot_speed = 0.0
					hud.reaction("DOT", "Pulling over. Hang on.")
				else:
					hud.hint("She's still rolling.", 3.0)
			else:
				marge.driver = "none"
				marge.speed = 0.0
				player.step_outside()
		"door_in":
			player.step_inside()
	_show_crew()


## Dot rides in the passenger seat, or drives when you're up and about.
func _show_crew() -> void:
	var b: Node3D = marge.body
	(b.get_node("Driver") as Node3D).visible = false
	(b.get_node("FPArms") as Node3D).visible = player.mode == PlayerScript.Mode.SEAT
	dot_node.position.x = -.55 if marge.driver == "dot" else .55


func _dress_cabin() -> void:
	var b: Node3D = marge.body
	(b.get_node("CrewInside") as Node3D).visible = false
	dot_node = preload("res://game/characters/road_actor.gd").new("DOT","drive")
	dot_node.position = Vector3(.55,1.45,-3.3)
	b.add_child(dot_node)
	biscuit = preload("res://assets/models/biscuit.glb").instantiate()
	biscuit.name = "Biscuit"
	var coat := ShaderMaterial.new()
	coat.shader = preload("res://game/shaders/coat_ink.gdshader")
	var enamel := coat.duplicate() as ShaderMaterial
	enamel.set_shader_parameter("enamel",true)
	for part in biscuit.find_children("*","MeshInstance3D",true,false):
		part.material_override = enamel if part.name in ["EyeL","EyeR","Scarf"] else coat
	biscuit.position = Vector3(-0.72, RigBuilder.FLOOR_V + 0.12, 3.65)
	b.add_child(biscuit)
	b.add_child(preload("res://assets/models/crew_bay.glb").instantiate())


func _on_crash(impact: float) -> void:
	if player.mode != PlayerScript.Mode.WORLD:
		player.shake(clampf(impact / 8.0, 0.2, 1.0))


## Colliders for walking: every solid thing near the road.
func _build_colliders() -> void:
	var sb := StaticBody3D.new()
	sb.name = "WorldColliders"
	for c in Solids.circles:
		if absf(c.x - Route.x_at(c.y)) > COLLIDER_REACH or c.y > ROAD_START + 40.0:
			continue
		var cyl := CylinderShape3D.new()
		cyl.radius = c.z
		cyl.height = 8.0
		var cs := CollisionShape3D.new()
		cs.shape = cyl
		cs.position = Vector3(c.x, Ground.height(c.x, c.y) + 3.0, c.y)
		sb.add_child(cs)
	add_child(sb)


## The ground you walk on: a patch of heightfield that follows you around.
func _make_ground_tile() -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = "GroundTile"
	var cs := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = 65
	hm.map_depth = 65
	cs.shape = hm
	sb.add_child(cs)
	return sb


func _follow_ground_tile() -> void:
	var p := player.global_position
	if Vector2(p.x - _tile_center.x, p.z - _tile_center.z).length() < 12.0:
		return
	_tile_center = Vector3(round(p.x), 0.0, round(p.z))
	var hm: HeightMapShape3D = (_ground_tile.get_child(0) as CollisionShape3D).shape
	var data := PackedFloat32Array()
	data.resize(65 * 65)
	for j in 65:
		for i in 65:
			data[j * 65 + i] = Ground.height(_tile_center.x + i - 32, _tile_center.z + j - 32)
	hm.map_data = data
	_ground_tile.global_position = _tile_center


func _mat(n: GeometryInstance3D) -> ShaderMaterial:
	if n is MeshInstance3D:
		return ((n as MeshInstance3D).mesh as QuadMesh).material as ShaderMaterial
	return ((n as CPUParticles3D).mesh as QuadMesh).material as ShaderMaterial


# Haulers mark the two sides of the Kettle with knotted strips of cloth.
# The ones beyond the line have faded to pencil blue.
