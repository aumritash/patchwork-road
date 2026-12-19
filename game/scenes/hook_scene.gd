extends Node3D
## The marketing hook scene. Old Marge, the crew's rolling home, runs a
## Sunbleach road with Picker raiders on her tail. She crosses the Seam into
## Frostwood; the art style changes, the Pickers brake hard at the border and
## won't follow, and something in the Frostwood treeline watches her pass.
##
## Run it normally to watch the drive with a chase camera.
## User args (after `--`):
##   --shots         render the preset stills to out/shots/ and quit
##   --shot=NAME     render one preset only
##   --rig=NAME      drive with a named camera rig (see RIGS)
##   --clip=NAME     play one preset clip (see CLIPS) and quit; pair it with
##                   Godot's --write-movie and --fixed-fps to record it

const Seam := preload("res://game/world/seam.gd")
const Route := preload("res://game/world/route.gd")
const TerrainBuilder := preload("res://game/world/terrain_builder.gd")
const Props := preload("res://game/world/props.gd")
const Threats := preload("res://game/world/threats.gd")
const RigBuilder := preload("res://game/vehicle/rig_builder.gd")
const INK_POST := preload("res://game/shaders/ink_post.gdshader")

## Camera presets: the rig sits at `z` on the road; `cam` is in the rig's
## frame (x right, y up, -z forward); the camera looks at the rig plus `look`.
const SHOTS := [
	{"name": "01_ribcage_chase", "z": -96.0, "cam": Vector3(-10.0, 2.4, -22.0), "look": Vector3(3.0, 5.5, 14.0), "fov": 50.0},
	{"name": "02_seam_side", "z": -165.0, "cam": Vector3(24.0, 4.5, 4.0), "look": Vector3(0.0, 3.5, -2.0), "fov": 44.0},
	{"name": "03_chase_into_frost", "z": -150.0, "cam": Vector3(5.0, 9.5, 36.0), "look": Vector3(0.0, 3.0, -22.0), "fov": 55.0},
	{"name": "04_frostwood_watchers", "z": -300.0, "cam": Vector3(11.0, 1.4, 4.0), "look": Vector3(-12.0, 8.0, -16.0), "fov": 55.0},
	{"name": "05_aerial_seam", "z": -166.0, "cam": Vector3(32.0, 40.0, 38.0), "look": Vector3(0.0, 0.0, 4.0), "fov": 48.0},
	{"name": "06_port_nowhere", "z": 120.0, "cam": Vector3(60.0, 20.0, -40.0), "look": Vector3(-110.0, 22.0, 95.0), "fov": 40.0, "pickers": false},
	{"name": "07_rig_portrait", "z": 12.0, "cam": Vector3(-9.5, 3.0, -13.0), "look": Vector3(0.0, 3.4, 0.5), "fov": 40.0, "pickers": false},
	# Before and after: the starting truck parked beside the grown rig.
	# First person: you live in this truck. "frame": "body" puts the camera in the
	# cabin's frame so it rides the suspension with you.
	{"name": "09_fp_driver_seam", "z": -150.0, "frame": "body", "cam": Vector3(-0.55, 2.86, -3.22), "look": Vector3(-0.35, 1.5, -13.2), "fov": 72.0,
			"driver": "none", "arms": true, "crew": "inside"},
	{"name": "10_fp_cabin_life", "z": -150.0, "frame": "body", "cam": Vector3(0.0, 3.02, 2.4), "look": Vector3(-0.05, 2.65, -3.0), "fov": 74.0,
			"driver": "dot", "crew": "inside"},
	{"name": "11_fp_window_stilt", "z": -319.5, "frame": "body", "cam": Vector3(-0.8, 2.62, 1.1), "look": Vector3.ZERO, "look_stilt": [1, 8.5], "fov": 76.0,
			"driver": "dot", "crew": "inside"},
	{"name": "12_fp_rear_pickers", "z": -96.0, "frame": "body", "cam": Vector3(-0.05, 3.0, 2.3), "look": Vector3(0.0, 2.8, 6.0), "fov": 62.0,
			"driver": "dot", "crew": "inside"},
	{"name": "08_rig_growth", "z": 70.0, "cam": Vector3(-36.0, 1.6, -5.0), "look": Vector3(0.0, 4.4, -5.0), "fov": 36.0, "pickers": false,
			"extra_rigs": [{"modules": RigBuilder.MODULES_START, "offset": Vector3(0.0, 0.0, -19.0)}]},
]

## Camera rigs for driving and clips, in the rig's frame. `lag` smooths the
## follow (0 = rigid); `sway` adds a little handheld drift in metres.
const RIGS := {
	"chase": {"cam": Vector3(5.0, 9.5, 36.0), "look": Vector3(0.0, 3.0, -22.0), "fov": 55.0, "lag": 4.0, "sway": 0.2},
	"front_chase": {"cam": Vector3(-5.0, 3.0, -24.0), "look": Vector3(0.5, 3.6, 12.0), "fov": 50.0, "lag": 3.0, "sway": 0.15},
	"side": {"cam": Vector3(25.0, 5.5, 2.0), "look": Vector3(0.0, 3.2, 1.0), "fov": 42.0, "lag": 5.0, "sway": 0.12},
	"front": {"cam": Vector3(-6.5, 2.2, -21.0), "look": Vector3(1.0, 5.0, 14.0), "fov": 48.0, "lag": 5.0, "sway": 0.08},
	"low": {"cam": Vector3(4.4, 0.6, 3.0), "look": Vector3(0.0, 2.0, -20.0), "fov": 60.0, "lag": 0.0, "sway": 0.03},
	# First person, on foot inside the moving truck. Keys: [clip progress,
	# position in the cabin's frame, yaw (0 = ahead, 180 = behind, 270 = left), pitch].
	"walk": {"frame": "body", "fov": 74.0, "driver": "dot", "crew": "inside", "path": [
		[0.0, Vector3(-0.05, 3.0, 2.6), 180.0, -3.0],
		[0.16, Vector3(-0.05, 3.0, 2.6), 180.0, -3.0],
		[0.34, Vector3(0.0, 3.0, 2.2), 360.0, -4.0],
		[0.8, Vector3(0.0, 3.0, -1.5), 360.0, -4.0],
		[1.0, Vector3(-0.05, 2.95, -2.3), 360.0, -6.0]]},
}

## Preset clips: the rig drives `from` -> `to` (road z) at `speed` m/s.
## The Seam crosses the road at about z = -170.
const CLIPS := {
	"crossing_front": {"from": -92.0, "to": -228.0, "speed": 15.0, "rig": "front_chase"},
	"crossing_chase": {"from": -112.0, "to": -228.0, "speed": 15.0, "rig": "chase"},
	"crossing_side": {"from": -128.0, "to": -212.0, "speed": 13.0, "rig": "side"},
	"crossing_low": {"from": -140.0, "to": -205.0, "speed": 15.0, "rig": "low"},
	"desert_cruise": {"from": 30.0, "to": -60.0, "speed": 14.0, "rig": "front"},
	"fp_walk": {"from": -118.0, "to": -205.0, "speed": 13.0, "rig": "walk"},
}

## Picker buggies: lane offset (m, + = driver's right) and gap behind the rig.
const PICKERS := [[-2.6, 15.0, 11], [3.0, 23.0, 12], [-0.5, 33.0, 13]]
const PICKER_DECEL := 16.0

var rig_node: Node3D
var body: Node3D
var crew: Node3D
var turret: Node3D
var trailer: Node3D
var wheels: Array[Node3D] = []
var pickers: Array[Dictionary] = []
var skimmers: Node3D
var stilt_targets: Array[Vector3] = []
var rig_dust: CPUParticles3D
var camera: Camera3D
var post: MeshInstance3D
var snow: CPUParticles3D
var sun: DirectionalLight3D

var rig_z := 120.0
var speed := 15.0
var clock := 0.0
var rig := "chase"
var clip_end := -INF
var clip_from := 0.0
var cam_pos := Vector3.ZERO
var cam_ready := false


func _ready() -> void:
	RenderingServer.global_shader_parameter_set("seam_z", Seam.Z)
	RenderingServer.global_shader_parameter_set("seam_width", Seam.STYLE_EDGE)
	_build_environment()
	add_child(TerrainBuilder.build_terrain())
	add_child(TerrainBuilder.build_road())
	add_child(Props.build_all())
	var threats := Threats.build_set()
	add_child(threats)
	skimmers = threats.get_node("Skimmers")
	stilt_targets = Threats.stilt_positions()
	_build_rig()
	_build_pickers()
	camera = Camera3D.new()
	camera.near = 0.05
	camera.far = 4000.0
	add_child(camera)
	camera.make_current()
	post = _make_post()
	camera.add_child(post)
	snow = Props.make_snow()
	add_child(snow)

	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--rig="):
			rig = a.get_slice("=", 1)
		if a.begins_with("--clip="):
			var c: Dictionary = CLIPS[a.get_slice("=", 1)]
			rig_z = c["from"]
			clip_from = c["from"]
			clip_end = c["to"]
			speed = c["speed"]
			rig = c["rig"]
	if "--shots" in args:
		_render_shots("")
		return
	for a in args:
		if a.begins_with("--shot="):
			_render_shots(a.get_slice("=", 1))
			return
	_set_view(RIGS.get(rig, {}))
	_reset_pickers(rig_z)
	_update_drive(0.0)


func _build_rig() -> void:
	rig_node = RigBuilder.build(RigBuilder.MODULES_HERO)
	add_child(rig_node)
	body = rig_node.get_node("Body")
	crew = rig_node.get_node_or_null("Crew")
	turret = rig_node.get_node_or_null("Turret")
	for c in rig_node.get_children():
		if c.name.begins_with("Wheel"):
			wheels.append(c)
	if rig_node.has_meta("trailer"):
		trailer = rig_node.get_meta("trailer")
		add_child(trailer)
		for c in trailer.get_children():
			if c.name == "Wheel":
				wheels.append(c)
	rig_dust = Threats.make_puffs(Threats.DUST, 1.6, 2.5, 1.5, 60)
	add_child(rig_dust)


func _build_pickers() -> void:
	for p in PICKERS:
		var node := Threats.buggy(p[2])
		add_child(node)
		var ws: Array[Node3D] = []
		for c in node.get_children():
			if c.name == "Wheel":
				ws.append(c)
		pickers.append({"node": node, "lane": p[0], "gap": p[1], "z": 0.0, "v": 0.0, "braking": false, "skid": 0.0, "wheels": ws})


func _process(delta: float) -> void:
	if not is_processing():
		return
	_update_drive(delta)


func _update_drive(delta: float) -> void:
	clock += delta
	rig_z -= speed * delta
	if clip_end > -INF and rig_z <= clip_end:
		get_tree().quit()
		return
	if rig_z < -900.0:
		rig_z = 120.0
		_reset_pickers(rig_z)
	_place_rig(rig_z, clock)
	_step_pickers(delta)
	_aim_turret()
	skimmers.rotate_y(delta * 0.22)
	var r: Dictionary = RIGS.get(rig, RIGS["chase"])
	if r.has("path"):
		_walk_camera(r)
		_follow_snow()
		return
	var sway := Vector3(sin(clock * 0.9) + sin(clock * 2.3) * 0.4, sin(clock * 1.3 + 1.0) * 0.7, 0.0) * float(r["sway"])
	var target: Vector3 = rig_node.global_transform * (Vector3(r["cam"]) + sway)
	var lag: float = r["lag"]
	if not cam_ready or lag <= 0.0:
		cam_pos = target
		cam_ready = true
	else:
		cam_pos = cam_pos.lerp(target, 1.0 - exp(-lag * delta))
	camera.fov = r["fov"]
	camera.global_position = cam_pos
	camera.look_at(rig_node.global_transform * Vector3(r["look"]), Vector3.UP)
	_follow_snow()


func _place_rig(z: float, t: float) -> void:
	var pos := Route.point(z) + Vector3(0.0, TerrainBuilder.ROAD_Y, 0.0)
	rig_node.global_transform = Transform3D(Basis.looking_at(Route.forward(z), Vector3.UP), pos)
	# Suspension: the heavy cabin rolls and pitches a little.
	body.position.y = sin(t * 7.0) * 0.03 + sin(t * 2.7) * 0.025
	body.rotation.z = sin(t * 1.9) * 0.014
	body.rotation.x = sin(t * 2.3 + 0.5) * 0.006
	if crew:
		crew.transform = body.transform
	if turret:
		turret.position.y = RigBuilder.ROOF_V + 0.08 + body.position.y
	if trailer:
		var hitch: Vector3 = rig_node.global_transform * Vector3(rig_node.get_meta("hitch_local"))
		var axle := Route.point(hitch.z + 3.6) + Vector3(0.0, TerrainBuilder.ROAD_Y, 0.0)
		var fwd := hitch - axle
		fwd.y = 0.0
		trailer.global_transform = Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP), axle)
	for w in wheels:
		w.rotation.x = z / float(w.get_meta("radius"))
	# Dust in Sunbleach, snow spray in Frostwood.
	rig_dust.global_position = rig_node.global_transform * Vector3(0, 0.5, 5.4)
	for m in [_post_mat(), _snow_mat()]:
		m.set_shader_parameter("home_inv", body.global_transform.affine_inverse())
	var mat: StandardMaterial3D = (rig_dust.mesh as SphereMesh).material
	mat.albedo_color = Color("e8eef8") if Seam.d(pos.x, pos.z) > 0.0 else Threats.DUST


## Pickers keep pace behind the rig until they reach the Seam, then brake
## hard and skid to a stop: they won't cross into Frostwood.
func _reset_pickers(z: float) -> void:
	for p in pickers:
		p["z"] = z + float(p["gap"])
		p["v"] = speed
		p["braking"] = false
		p["skid"] = 0.0


func _step_pickers(delta: float) -> void:
	for p in pickers:
		var node: Node3D = p["node"]
		var lane: float = p["lane"]
		var z: float = p["z"]
		var stop_z := Seam.z_at(Route.x_at(z) + lane) + Seam.RAGGED + 7.0
		if not p["braking"]:
			var target := rig_z + float(p["gap"]) + sin(clock * 0.8 + lane) * 2.0
			z = lerpf(z, target, 1.0 - exp(-3.0 * delta)) if delta > 0.0 else target
			p["v"] = speed
			if z - stop_z < float(p["v"]) * float(p["v"]) / (2.0 * PICKER_DECEL):
				p["braking"] = true
		else:
			var v: float = maxf(float(p["v"]) - PICKER_DECEL * delta, 0.0)
			z -= (float(p["v"]) + v) * 0.5 * delta
			p["v"] = v
			p["skid"] = lerpf(float(p["skid"]), signf(lane + 0.01) * 0.7, 1.0 - exp(-2.5 * delta))
		p["z"] = z
		var pos := Route.point(z) + Route.right(z) * lane + Vector3(0.0, TerrainBuilder.ROAD_Y, 0.0)
		var b := Basis.looking_at(Route.forward(z), Vector3.UP) * Basis(Vector3.UP, float(p["skid"]))
		var bounce := sin(clock * 11.0 + lane * 3.0) * 0.06 * float(p["v"]) / maxf(speed, 1.0)
		node.global_transform = Transform3D(b, pos + Vector3(0, bounce, 0))
		for w in p["wheels"]:
			w.rotation.x = z / float(w.get_meta("radius"))
		var dust: CPUParticles3D = node.get_node("Dust")
		dust.emitting = float(p["v"]) > 1.0


## The gunner tracks the nearest Picker; with none close, the turret faces back.
func _aim_turret() -> void:
	if turret == null:
		return
	var best := INF
	var target := rig_node.global_transform * Vector3(0, 4.0, 30.0)
	for p in pickers:
		var node: Node3D = p["node"]
		var d := node.global_position.distance_to(rig_node.global_position)
		if d < best and d < 70.0:
			best = d
			target = node.global_position + Vector3(0, 1.0, 0)
	# In Frostwood the gunner tracks the nearest Stilt instead.
	for sp in stilt_targets:
		var d := sp.distance_to(rig_node.global_position)
		if d < best and d < 45.0:
			best = d
			target = sp + Vector3(0, 9.0, 0)
	var local := rig_node.global_transform.affine_inverse() * target - turret.position
	turret.rotation.y = atan2(-local.x, -local.z)


## First-person camera on a keyed path through the cabin, driven by clip
## progress, with a little head bob while walking.
func _walk_camera(r: Dictionary) -> void:
	var span := clip_from - clip_end
	var prog := clampf((clip_from - rig_z) / span, 0.0, 1.0) if span > 0.0 else 0.0
	var keys: Array = r["path"]
	var k := 0
	while k < keys.size() - 2 and prog > float(keys[k + 1][0]):
		k += 1
	var a: Array = keys[k]
	var b: Array = keys[k + 1]
	var f := smoothstep(float(a[0]), float(b[0]), prog)
	var pos: Vector3 = Vector3(a[1]).lerp(Vector3(b[1]), f)
	var moving := Vector3(a[1]).distance_to(Vector3(b[1])) > 0.2
	if moving:
		pos += Vector3(sin(clock * 4.6) * 0.012, absf(sin(clock * 4.6)) * 0.035, 0.0)
	var yaw := deg_to_rad(lerpf(float(a[2]), float(b[2]), f))
	var pitch := deg_to_rad(lerpf(float(a[3]), float(b[3]), f))
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	var frame := _frame(r)
	camera.fov = r["fov"]
	camera.global_position = frame * pos
	camera.look_at(frame * (pos + dir), Vector3.UP)


## Who is where for a shot or rig: "driver" (hauler, dot, none), "arms"
## (your own arms on the wheel), "crew" (roof, inside).
func _set_view(v: Dictionary) -> void:
	var b := rig_node.get_node("Body")
	var driver: String = v.get("driver", "hauler")
	b.get_node("Driver").visible = driver == "hauler"
	b.get_node("DriverDot").visible = driver == "dot"
	b.get_node("FPArms").visible = v.get("arms", false)
	var inside: bool = v.get("crew", "roof") == "inside"
	b.get_node("CrewInside").visible = inside
	if crew:
		crew.visible = not inside
	# First-person views keep the cabin in Marge's own ink style.
	for m in [_post_mat(), _snow_mat()]:
		m.set_shader_parameter("home_on", 1.0 if v.get("frame", "") == "body" else 0.0)


func _post_mat() -> ShaderMaterial:
	return (post.mesh as QuadMesh).material as ShaderMaterial


func _snow_mat() -> ShaderMaterial:
	return (snow.mesh as QuadMesh).material as ShaderMaterial


## The frame a camera position is given in: the rig, or the bouncing cabin.
func _frame(v: Dictionary) -> Transform3D:
	return body.global_transform if v.get("frame", "rig") == "body" else rig_node.global_transform


func _follow_snow() -> void:
	snow.global_position = camera.global_position - camera.global_transform.basis.z * 24.0


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f6e6c4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a993b8")
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# A low afternoon sun: long shadows, hard light.
	sun = DirectionalLight3D.new()
	sun.light_color = Color("ffe6c4")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	sun.rotation = Vector3(deg_to_rad(-27.0), deg_to_rad(212.0), 0.0)
	add_child(sun)


func _make_post() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var mat := ShaderMaterial.new()
	mat.shader = INK_POST
	mat.set_shader_parameter("sun_dir", sun.global_transform.basis.z)
	quad.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "InkPost"
	mi.mesh = quad
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Run the chase forward to a given rig position so stills match the clips.
func _simulate_to(z: float, with_pickers: bool) -> void:
	# Start in Sunbleach so the Pickers are chasing, not already past the Seam.
	rig_z = maxf(z + 75.0, -95.0)
	_reset_pickers(rig_z)
	var dt := 1.0 / 30.0
	while rig_z > z:
		rig_z = maxf(rig_z - speed * dt, z)
		clock += dt
		_place_rig(rig_z, clock)
		_step_pickers(dt)
	_aim_turret()
	for p in pickers:
		(p["node"] as Node3D).visible = with_pickers


func _render_shots(only: String) -> void:
	set_process(false)
	var dir := "res://out/shots"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for s in SHOTS:
		if only != "" and s["name"] != only:
			continue
		_simulate_to(s["z"], s.get("pickers", true))
		_set_view(s)
		var extras: Array[Node3D] = []
		for e: Dictionary in s.get("extra_rigs", []):
			var extra := RigBuilder.build(e["modules"])
			add_child(extra)
			var pos := rig_node.global_transform * Vector3(e["offset"])
			pos.y = TerrainBuilder.height(pos.x, pos.z)
			extra.global_transform = Transform3D(rig_node.global_transform.basis, pos)
			extras.append(extra)
		camera.fov = s["fov"]
		var frame := _frame(s)
		camera.global_position = frame * Vector3(s["cam"])
		var look: Vector3 = frame * Vector3(s["look"])
		if s.has("look_stilt"):
			look = stilt_targets[s["look_stilt"][0]] + Vector3(0, s["look_stilt"][1], 0)
		camera.look_at(look, Vector3.UP)
		_follow_snow()
		snow.restart()
		for i in 3:
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := ProjectSettings.globalize_path(dir + "/" + s["name"] + ".png")
		img.save_png(path)
		print("shot: ", path)
		for extra in extras:
			extra.queue_free()
	get_tree().quit()
