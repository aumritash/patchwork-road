extends RefCounted
## The look every scene shares: the sky colour and ambient light, the low
## afternoon sun, and the full-screen ink pass. The hook scene (marketing) and
## the demo both build their worlds on it.

const Seam := preload("res://game/world/seam.gd")
const INK_POST := preload("res://game/shaders/ink_post.gdshader")


## Tells the shaders where the Seam is. Call once when a scene starts.
static func set_globals() -> void:
	RenderingServer.global_shader_parameter_set("seam_z", Seam.boundary())
	RenderingServer.global_shader_parameter_set("seam_width", Seam.STYLE_EDGE)


## Adds the WorldEnvironment and the sun to `parent`, and returns the sun.
static func build_environment(parent: Node) -> DirectionalLight3D:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f6e6c4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a2acae")
	env.ambient_light_energy = 0.89
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	parent.add_child(we)
	# A low afternoon sun: long shadows, hard light.
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color("ffcf95")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	sun.rotation = Vector3(deg_to_rad(-19.0), deg_to_rad(201.0), 0.0)
	parent.add_child(sun)
	return sun


## The full-screen ink pass. Parent it to the camera. `sun` must be in the tree.
static func make_post(sun: DirectionalLight3D) -> MeshInstance3D:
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
