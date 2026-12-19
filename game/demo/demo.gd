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
##   --start=Z     start with Marge on the road at Z (the Seam is at about -170)
##   --bot=NAME    play by itself (bot.gd) and save captures to out/demo/

const Stage := preload("res://game/world/stage.gd")
const Seam := preload("res://game/world/seam.gd")
const Route := preload("res://game/world/route.gd")
const Solids := preload("res://game/world/solids.gd")
const TerrainBuilder := preload("res://game/world/terrain_builder.gd")
const Props := preload("res://game/world/props.gd")
const Threats := preload("res://game/world/threats.gd")
const FigureKit := preload("res://game/characters/figure_kit.gd")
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
const PauseMenu := preload("res://game/demo/pause_menu.gd")
const Sound := preload("res://game/demo/sound.gd")

## Where the demo starts: on Route Nine, well north of Port Nowhere.
const START_Z := 700.0
const ROAD_START := 760.0
## How far from the road solid things get colliders for walking (metres).
const COLLIDER_REACH := 140.0

var marge: MargeScript
var player: PlayerScript
var camera: Camera3D
var hud: HudScript
var sun: DirectionalLight3D
var post: MeshInstance3D
var snow: CPUParticles3D
var solids: SolidGrid
var dot_node: Node3D
var biscuit: Node3D
var dust: CPUParticles3D
var pickers: PickerScript
var gun: HarpoonGun
var night: NightScript
var director: Director
var menu: PauseMenu
var sound: Sound
var _bot := false

var _ground_tile: StaticBody3D
var _tile_center := Vector3(INF, 0.0, INF)
var _paused := false


func _ready() -> void:
	Controls.setup()
	# UI scales with the window; the 3D view fills it.
	var win := get_tree().root
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i(1920, 1080)
	get_tree().physics_interpolation = true

	Stage.set_globals()
	sun = Stage.build_environment(self)
	Solids.clear()
	add_child(TerrainBuilder.build_terrain())
	add_child(TerrainBuilder.build_road(ROAD_START))
	add_child(Props.build_all())
	add_child(Threats.build_set(false))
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
	dust = Threats.make_puffs(Threats.DUST, 1.4, 2.2, 1.3, 50)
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
	_bot = bot != ""
	menu = PauseMenu.new()
	menu.name = "PauseMenu"
	menu.capture_mouse = not _bot
	add_child(menu)
	menu.toggled.connect(_on_pause)
	menu.settings_changed.connect(_apply_settings)
	menu.restart_requested.connect(_restart)
	menu.load_settings()
	if bot != "":
		var b: Node = BotScript.new()
		b.set("demo", self)
		b.set("plan", bot)
		add_child(b)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# After the bot, so a bot plan's first frame already sees the story set up.
	director.setup(self)
	sound = Sound.new()
	sound.name = "Sound"
	sound.marge = marge
	sound.player = player
	sound.hud = hud
	sound.night = night
	sound.pickers = pickers
	sound.gun = gun
	sound.director = director
	add_child(sound)
	sound.setup()
	_controls_hint()


func _controls_hint() -> void:
	await get_tree().create_timer(4.0).timeout
	hud.hint("W/S drive and brake · A/D steer · Space handbrake · F lights · E get up · Esc pause", 9.0)


func _process(_delta: float) -> void:
	var body_xf: Transform3D = marge.body.get_global_transform_interpolated()
	for m: ShaderMaterial in [_mat(post), _mat(snow)]:
		m.set_shader_parameter("home_inv", body_xf.affine_inverse())
		m.set_shader_parameter("home_on", 1.0)
	snow.global_position = camera.global_position - camera.global_transform.basis.z * 24.0
	dust.global_position = marge.global_transform * Vector3(0.0, 0.4, 5.4)
	dust.emitting = absf(marge.speed) > 3.0
	var mat: StandardMaterial3D = (dust.mesh as SphereMesh).material
	mat.albedo_color = Color("e8eef8") if Seam.d(marge.position.x, marge.position.z) > 0.0 else Threats.DUST
	var seated := player.mode == PlayerScript.Mode.SEAT
	hud.show_gauges(seated)
	hud.set_gauges(marge.speed, marge.hull, marge.lights_on)
	hud.set_aim("reticle" if player.mode == PlayerScript.Mode.TURRET else ("" if seated else "dot"))
	var f: Dictionary = player.focus
	if hud.card_showing() or player.frozen:
		hud.prompt("")
	elif not f.is_empty():
		hud.prompt("[E]  " + String(f["prompt"]))
	else:
		# Only offer to get up when she's nearly stopped; the hint and Dot
		# say how while you're driving.
		hud.prompt("[E]  Get up" if seated and absf(marge.speed) < 2.0 else "")


func _physics_process(_delta: float) -> void:
	if player.mode == PlayerScript.Mode.WORLD:
		_follow_ground_tile()
	if player.mode == PlayerScript.Mode.TURRET and not player.frozen and Input.is_action_pressed("fire") and gun.ready_to_fire():
		if gun.fire(player.view_transform()):
			player.shake(0.25)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("lights"):
		marge.set_lights(not marge.lights_on)
	elif event.is_action_pressed("horn"):
		sound.horn()
	elif event.is_action_pressed("advance") and hud.talking():
		hud.skip_line()
	elif event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_pause(paused: bool) -> void:
	_paused = paused


func _apply_settings(s: Dictionary) -> void:
	player.mouse_sensitivity = PauseMenu.mouse_to_radians(float(s["mouse"]))
	player.base_fov = float(s["fov"])
	player.invert_y = bool(s["invert_y"])
	player.head_bob = bool(s["head_bob"])
	var vol := float(s["volume"]) / 100.0
	AudioServer.set_bus_mute(0, vol <= 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(vol, 0.001)))
	if not _bot and DisplayServer.get_name() != "headless":
		var full := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(s["fullscreen"]) else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != full:
			DisplayServer.window_set_mode(full)


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


## Things you can use. Positions are in Marge's frame for "rig" ones.
func _interactables() -> Array[Dictionary]:
	var roof: float = Proxy.ROOF
	return [
		{"id": "seat", "frame": "rig", "pos": Vector3(-0.55, 2.4, -3.2), "prompt": "Take the wheel", "reach": 2.0, "modes": ["RIG"]},
		{"id": "ladder", "frame": "rig", "pos": Vector3(-0.75, 2.7, 0.38), "prompt": "Climb to the roof", "reach": 1.9, "modes": ["RIG"]},
		{"id": "hatch", "frame": "rig", "pos": Vector3(-0.75, roof + 0.05, 0.7), "prompt": "Climb down", "reach": 2.3, "modes": ["RIG"]},
		{"id": "turret", "frame": "rig", "pos": Vector3(0.0, roof + 0.8, -1.55), "prompt": "Man June's harpoon gun", "reach": 2.8, "modes": ["RIG"]},
		{"id": "door_out", "frame": "rig", "pos": Vector3(-0.07, 2.5, 4.75), "prompt": "Step outside", "reach": 1.8, "modes": ["RIG"]},
		{"id": "door_in", "frame": "rig", "pos": Vector3(-0.07, 2.2, 4.95), "prompt": "Climb aboard", "reach": 2.6, "modes": ["WORLD"]},
	]


func _on_interact(id: String) -> void:
	match id:
		"seat":
			player.sit()
		"leave_seat":
			player.stand_from_seat()
			if absf(marge.speed) > 1.5:
				marge.driver = "dot"
				marge.autopilot_speed = maxf(marge.speed, 10.0)
				hud.say("DOT", "Got her. Go on.")
			else:
				marge.driver = "none"
		"ladder":
			player.climb_to_roof()
		"hatch":
			player.climb_down()
		"turret":
			player.man_turret()
		"leave_turret":
			player.leave_turret()
		"door_out":
			if absf(marge.speed) > 1.0:
				if marge.driver == "dot":
					marge.autopilot_speed = 0.0
					hud.say("DOT", "Pulling over. Hang on.")
				else:
					hud.hint("She's still rolling.", 3.0)
			else:
				player.step_outside()
		"door_in":
			player.step_inside()
	_show_crew()


## Dot rides in the passenger seat, or drives when you're up and about.
func _show_crew() -> void:
	var b: Node3D = marge.body
	(b.get_node("Driver") as Node3D).visible = false
	(b.get_node("FPArms") as Node3D).visible = player.mode == PlayerScript.Mode.SEAT
	dot_node.position.x = 0.0 if marge.driver == "dot" else 1.1


func _dress_cabin() -> void:
	var b: Node3D = marge.body
	(b.get_node("CrewInside") as Node3D).visible = false
	dot_node = b.get_node("DriverDot")
	dot_node.visible = true
	var st := MeshKit.begin()
	FigureKit.dog(st, Transform3D(Basis(Vector3.UP, PI * 0.8), Vector3(-0.72, RigBuilder.FLOOR_V + 0.12, 3.65)))
	biscuit = MeshInstance3D.new()
	biscuit.name = "Biscuit"
	(biscuit as MeshInstance3D).mesh = MeshKit.finish(st)
	b.add_child(biscuit)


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
