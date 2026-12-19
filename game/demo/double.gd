extends Node3D
## A visual snapshot. Never duplicate driving logic, occupants, lights or colliders.
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
var beams := Node3D.new()


func setup(game) -> void:
	name = "OtherMarge"
	var m = game.marge
	var z: float = m.position.z-26.
	position = Route.point(z)
	position.y = Ground.height(position.x,z)
	var facing: Vector3 = m.position-position
	facing.y = 0.
	basis = Basis.looking_at(facing)*Basis(Vector3.UP,.42)
	var skin := Node3D.new()
	add_child(skin)
	skin.scale = m.model.scale
	var inv: Transform3D = m.model.global_transform.affine_inverse()
	for part: MeshInstance3D in m.model.find_children("*","MeshInstance3D",true,false):
		if not part.is_visible_in_tree() or part.mesh==null or part.skin or part==game.run.lamp_bulbs or part.name in ["FPArms","Glow"]: continue
		var xf := inv*part.global_transform
		# Leave the cab empty behind the dark glass.
		if xf.origin.y>1.4 and xf.origin.y<3.8 and absf(xf.origin.x)<1.29: continue
		var copy := MeshInstance3D.new()
		copy.mesh = part.mesh
		copy.material_override = part.material_override
		copy.transform = xf
		skin.add_child(copy)
	var rim := OmniLight3D.new()
	skin.add_child(rim)
	rim.position = Vector3(-3.5,5.6,1.4)
	rim.omni_range = 10.
	rim.light_energy = 1.8
	rim.light_color = Color("859fde")
	skin.add_child(beams)
	beams.hide()
	for side: float in [-1.,1.]:
		var lamp := SpotLight3D.new()
		beams.add_child(lamp)
		lamp.position = Vector3(.92*side,1.75,-4.83)
		lamp.rotation.x = -.13
		lamp.light_color = Color("ffe1a2")
		lamp.light_energy = 26.
		lamp.spot_angle = 34.
		lamp.spot_range = 33.
		lamp.spot_attenuation = .47
		var flare := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(3.2,3.2)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.render_priority = 125
		var glow := GradientTexture2D.new()
		glow.fill = GradientTexture2D.FILL_RADIAL
		glow.fill_from = Vector2(.5,.5)
		glow.fill_to = Vector2(1.,.5)
		glow.gradient = Gradient.new()
		glow.gradient.offsets = PackedFloat32Array([0.,.13,.34,1.])
		glow.gradient.colors = PackedColorArray([Color.WHITE,Color("fff1be"),Color(1.,.64,.21,.34),Color(1.,.45,.19,0.)])
		mat.albedo_texture = glow
		quad.material = mat
		flare.mesh = quad
		flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beams.add_child(flare)
		flare.position = lamp.position+Vector3.FORWARD*.22
	reset_physics_interpolation()


func ignite() -> void:
	beams.show()
