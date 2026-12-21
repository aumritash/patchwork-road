extends Node3D
## Small pieces that ride the suspension in Marge's local coordinates.
const Glass := preload("res://game/shaders/windscreen.gdshader")
var game
var blades: Array[Node3D] = []
var glass := ShaderMaterial.new()
var time := 0.
var snow := 0.
var dirt := 0.
var rattle := 0.
var phase := 0.
var since_wipe := 10.
var cup: Node3D
var toggle := Node3D.new()
var tape := Node3D.new()


func box(parent: Node3D, at: Vector3, size: Vector3, c: String) -> MeshInstance3D:
	return game.keepsakes._box(parent,at,size,Color(c))


func setup(scene: Node) -> void:
	game = scene
	add_child(toggle)
	toggle.position = Vector3(-.99,2.31,-3.995)
	box(self,toggle.position,Vector3(.129,.179,.069),"2a2527")
	box(toggle,Vector3(0,0,.072),Vector3(.037,.037,.112),"b99770")
	box(toggle,Vector3(0,0,.123),Vector3(.071,.069,.051),"d05b2c")
	add_child(tape)
	tape.position = Vector3(.105,2.318,-4.27)
	tape.rotation.y = -.16
	box(tape,Vector3.ZERO,Vector3(.222,.031,.142),"362b27")
	box(tape,Vector3(0,.016,0),Vector3(.204,.004,.107),"e1c188")
	box(tape,Vector3(0,.019,.016),Vector3(.175,.003,.043),"aa4026")
	box(tape,Vector3(0,.021,.016),Vector3(.048,.004,.017),"3b2724")
	var sticker := Label3D.new()
	sticker.text = "JUNE   /   40"
	sticker.font_size = 64
	sticker.pixel_size = .00037
	sticker.modulate = Color("271b18")
	sticker.outline_size = 0
	sticker.position = Vector3(0,.026,-.025)
	sticker.render_priority = 5
	sticker.double_sided = true
	sticker.rotation.x = -PI/2
	tape.add_child(sticker)
	# Dust caught in the sun coming through the split windshield.
	var motes := CPUParticles3D.new()
	motes.local_coords = true
	motes.position = Vector3(0,2.8,-3.73)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(1.,.39,.35)
	motes.gravity = Vector3(.012,-.014,.004)
	motes.amount = 55
	motes.lifetime = 3.5
	motes.preprocess = 3.
	motes.mesh = QuadMesh.new()
	motes.mesh.size = Vector2(.003,.003)
	var dust := StandardMaterial3D.new()
	dust.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.albedo_color = Color(1.,.88,.58,.45)
	motes.mesh.material = dust
	add_child(motes)
	glass.shader = Glass
	for s in [-1.,1.]:
		for i in 2:
			var spool := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.height = .003
			disc.top_radius = .019-i*.009
			disc.bottom_radius = disc.top_radius
			spool.mesh = disc
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("372825") if i==0 else Color("dbceb4")
			spool.material_override = m
			spool.position = Vector3(s*.051,.022+.002*i,.016)
			tape.add_child(spool)
		var pane := MeshInstance3D.new()
		pane.mesh = QuadMesh.new()
		pane.mesh.size = Vector2(1.11,1.015)
		pane.material_override = glass
		pane.rotation.x = .17
		pane.position = Vector3(s*.582,2.78,-4.507)
		add_child(pane)
		var blade := Node3D.new()
		blade.position = Vector3(s*.582,2.286,-4.61)
		add_child(blade)
		blades.append(blade)
		box(blade,Vector3(0,.22,0),Vector3(.013,.45,.017),"393234")
		box(blade,Vector3(0,.47,0),Vector3(.023,.50,.022),"211f23")
		box(blade,Vector3(0,.44,.012),Vector3(.028,.066,.017),"736453")
	cup = game.crew.mugs


func _process(dt: float) -> void:
	if not game: return
	time += dt
	var m = game.marge
	toggle.rotation.x = move_toward(toggle.rotation.x,-.51 if m.lights_on else .51,dt*10.)
	var moving := minf(1.,absf(m.speed)/12.)
	dirt = minf(1.,dirt+moving*dt*(.009+.06*game.run.storm+.06*m.loose)*(1.-m.snow_cover))
	snow = move_toward(snow,game.night.night,dt*.13)
	since_wipe += dt
	var manual: bool = game.player.mode==game.player.Mode.SEAT and not game.player.frozen and Input.is_action_just_pressed("wipe")
	if phase==0. and (manual or (snow>.09 and since_wipe>2.) or (dirt>.65 and since_wipe>7.)):
		phase = .001
		game.sound.attached(self,Vector3(0,2.4,-4.4),"scritch",-23.,.75)
	if phase>0.:
		if phase<.76 and phase+dt>=.76: dirt *= .5
		phase += dt
		if phase>=1.52:
			dirt *= .26
			since_wipe = 0.
			phase = 0.
	var sweep := .5-.5*cos(TAU*minf(1.,phase/1.52))
	var angle := lerpf(1.38,-1.0,sweep)
	for blade in blades:
		blade.basis = Basis(Vector3.RIGHT,.17)*Basis(Vector3.BACK,angle)
	glass.set_shader_parameter("blade",-angle)
	glass.set_shader_parameter("since_sweep",maxf(.18,since_wipe))
	glass.set_shader_parameter("dirt",dirt)
	glass.set_shader_parameter("frost",snow)
	rattle -= dt
	var lag: Vector3 = m.seat_offset
	cup.position = cup.position.lerp(Vector3(-lag.x*.66,0,lag.z*.88),1.-exp(-dt*8.))
	game.keepsakes.swing_speed.y -= lag.z*dt*3.
	if rattle<0 and moving>.2 and (absf(lag.z)>.042 or absf(lag.x)>.024 or absf(m.body.position.y)>.009):
		rattle = 1.7
		game.sound._layer("impact_metal_light_002",-23,.89)
		game.sound._layer("impact_wood_heavy_001",-22,.61)
