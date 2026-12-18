extends Node3D
## The marketing hook scene: Old Marge drives a Sunbleach road across the
## Seam into Frostwood, and the art style changes as she crosses.
##
## Run it normally to watch the drive with a chase camera.
## User args (after `--`):
##   --shots         render the preset stills to out/shots/ and quit
##   --shot=NAME     render one preset only
##   --drive=CAM     drive with a named camera rig (chase, side, front)

const Seam := preload("res://game/world/seam.gd")
const Route := preload("res://game/world/route.gd")
const TerrainBuilder := preload("res://game/world/terrain_builder.gd")
const Props := preload("res://game/world/props.gd")
const VanBuilder := preload("res://game/van/van_builder.gd")
const INK_POST := preload("res://game/shaders/ink_post.gdshader")

## Camera presets: the van sits at `van_z` on the road; `cam` is in the van's
## frame (x right, y up, -z forward); the camera looks at the van plus `look`.
const SHOTS := [
	{"name": "01_hero_desert", "van_z": -20.0, "cam": Vector3(-1.2, 1.0, -9.5), "look": Vector3(-2.4, 2.4, 0.0), "fov": 42.0},
	{"name": "02_seam_side", "van_z": -166.0, "cam": Vector3(21.0, 5.5, 15.0), "look": Vector3(0.0, 1.4, -3.0), "fov": 36.0},
	{"name": "03_chase_into_frost", "van_z": -128.0, "cam": Vector3(2.2, 2.6, 10.5), "look": Vector3(0.0, 1.8, -12.0), "fov": 55.0},
	{"name": "04_frostwood_front", "van_z": -480.0, "cam": Vector3(-4.5, 1.0, -9.0), "look": Vector3(0.0, 1.5, 0.0), "fov": 42.0},
	{"name": "05_aerial_seam", "van_z": -168.0, "cam": Vector3(28.0, 32.0, 30.0), "look": Vector3(0.0, 0.0, -6.0), "fov": 45.0},
	{"name": "06_port_nowhere", "van_z": 120.0, "cam": Vector3(60.0, 20.0, -40.0), "look": Vector3(-110.0, 22.0, 95.0), "fov": 40.0},
]

var van: Node3D
var body: Node3D
var wheels: Array[Node3D] = []
var camera: Camera3D
var post: MeshInstance3D
var snow: CPUParticles3D
var sun: DirectionalLight3D

var van_z := 120.0
var speed := 15.0
var clock := 0.0
var rig := "chase"
var cam_offset := Vector3(2.2, 2.6, 10.5)


func _ready() -> void:
	RenderingServer.global_shader_parameter_set("seam_z", Seam.Z)
	RenderingServer.global_shader_parameter_set("seam_width", Seam.STYLE_EDGE)
	_build_environment()
	add_child(TerrainBuilder.build_terrain())
	add_child(TerrainBuilder.build_road())
	add_child(Props.build_all())
	van = VanBuilder.build()
	add_child(van)
	body = van.get_node("Body")
	for c in van.get_children():
		if c.name.begins_with("Wheel"):
			wheels.append(c)
	camera = Camera3D.new()
	camera.near = 0.3
	camera.far = 4000.0
	add_child(camera)
	camera.make_current()
	post = _make_post()
	camera.add_child(post)
	snow = Props.make_snow()
	add_child(snow)

	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--drive="):
			rig = a.get_slice("=", 1)
	if "--shots" in args:
		_render_shots("")
		return
	for a in args:
		if a.begins_with("--shot="):
			_render_shots(a.get_slice("=", 1))
			return
	_update_drive(0.0)


func _process(delta: float) -> void:
	if not is_processing():
		return
	_update_drive(delta)


func _update_drive(delta: float) -> void:
	clock += delta
	van_z -= speed * delta
	if van_z < -900.0:
		van_z = 120.0
	_place_van(van_z, clock)
	match rig:
		"side":
			_place_camera(Vector3(14.0, 2.2, 0.0), Vector3(0, 1.6, 0), 50.0)
		"front":
			_place_camera(Vector3(4.2, 1.1, -8.5), Vector3(0, 1.5, 0), 42.0)
		_:
			_place_camera(cam_offset, Vector3(0.0, 1.8, -12.0), 55.0)
	_follow_snow()


func _place_van(z: float, t: float) -> void:
	var pos := Route.point(z) + Vector3(0.0, TerrainBuilder.ROAD_Y, 0.0)
	van.global_transform = Transform3D(Basis.looking_at(Route.forward(z), Vector3.UP), pos)
	# Suspension bob and a slight lean into the road's curve.
	body.position.y = sin(t * 9.0) * 0.025 + sin(t * 3.1) * 0.02
	body.rotation.z = sin(t * 2.3) * 0.012
	var spin := -z / VanBuilder.WHEEL_R
	for w in wheels:
		w.rotation.x = spin


func _place_camera(offset: Vector3, look: Vector3, fov: float) -> void:
	camera.fov = fov
	var xf := van.global_transform
	camera.global_position = xf * offset
	camera.look_at(xf * look, Vector3.UP)


func _follow_snow() -> void:
	snow.global_position = camera.global_position - camera.global_transform.basis.z * 30.0


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f6e6c4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9a9c9")
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color("fff1dc")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180.0
	sun.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(205.0), 0.0)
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


func _render_shots(only: String) -> void:
	set_process(false)
	var dir := "res://out/shots"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for s in SHOTS:
		if only != "" and s["name"] != only:
			continue
		_place_van(s["van_z"], 0.0)
		_place_camera(s["cam"], s["look"], s["fov"])
		_follow_snow()
		snow.restart()
		for i in 3:
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := ProjectSettings.globalize_path(dir + "/" + s["name"] + ".png")
		img.save_png(path)
		print("shot: ", path)
	get_tree().quit()
