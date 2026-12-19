extends Node3D
## An enamel kettle and swinging lamp, in Marge's local coordinates.
const Kit := preload("res://game/world/mesh_kit.gd")
const SPOUT := Vector3(-.757,2.565,1.)
var crew
var boiling := false
var heat := 0.
var clock := 0.
var swing := Vector2.ZERO
var velocity := Vector2.ZERO
var lantern := Node3D.new()
var bounce := OmniLight3D.new()
var light := OmniLight3D.new()
var steam := MeshInstance3D.new()
var vapour := ShaderMaterial.new()
var whistle := AudioStreamPlayer3D.new()


func setup(owner_crew) -> void:
	crew = owner_crew
	add_child(lantern)
	lantern.position = Vector3(-.84,3.68,1.71)
	var st := Kit.begin()
	var metal := Color("563224")
	var brass := Color("c18c4e")
	Kit.beam(st,Vector3.ZERO,Vector3.DOWN*.23,.013,metal)
	for s: float in [-1.,1.]:
		Kit.beam(st,Vector3.DOWN*.21,Vector3(0,-.34,s*.107),.015,brass)
		Kit.beam(st,Vector3(0,-.34,s*.107),Vector3(0,-.57,s*.107),.018,metal)
	for band in [[.62,.113,.106,.057],[.373,.135,.054,.077],[.307,.055,.05,.04]]:
		Kit.cylinder(st,Transform3D(Basis(),Vector3.DOWN*band[0]),band[1],band[2],band[3],12,metal,brass)
	crew._mesh(st,lantern)
	st = Kit.begin()
	Kit.limb(st,Vector3.DOWN*.574,Vector3.DOWN*.363,.092,.081,12,Color("ffce78"))
	var bulb: MeshInstance3D = crew._mesh(st,lantern)
	bulb.mesh.surface_set_material(0,Kit.glow())
	lantern.add_child(light)
	light.position = Vector3(.145,-.48,0)
	light.omni_range = 2.95
	light.light_color = Color("ffb366")
	light.shadow_enabled = false
	# Low, warm dashboard bounce keeps faces readable against bright desert windows.
	add_child(bounce)
	bounce.position = Vector3(.08,2.95,-3.97)
	bounce.light_color = Color("ffd7a4")
	bounce.omni_range = 1.67
	bounce.light_energy = .89
	bounce.shadow_enabled = false
	add_child(steam)
	steam.position = SPOUT+Vector3.UP*.327
	var plume := QuadMesh.new()
	plume.size = Vector2(.44,.654)
	vapour.shader = preload("res://game/shaders/kettle_steam.gdshader")
	vapour.render_priority = 126
	plume.material = vapour
	steam.mesh = plume
	steam.hide()
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(whistle)
	whistle.position = SPOUT
	whistle.volume_db = -14.
	whistle.unit_size = 1.6
	whistle.max_distance = 10.
	if not crew.game.sound.silent: whistle.stream = _tone()


func _tone() -> AudioStreamWAV:
	# A rising fundamental and a breathy overtone as the valve opens.
	var pcm := PackedByteArray()
	pcm.resize(48000)
	var phase := 0.
	var rng := RandomNumberGenerator.new()
	rng.seed = 81
	for i in 24000:
		var t := i/24000.
		var envelope := smoothstep(0.,.32,t)*(1.-smoothstep(.69,1.,t))
		phase += TAU*(684.+215.*smoothstep(0.,.65,t)+8.*sin(t*37.))/24000.
		var sample := .44*sin(phase)+.086*sin(phase*2.)+rng.randf_range(-.038,.038)
		pcm.encode_s16(i*2,int(32767.*sample*envelope))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 24000
	clip.data = pcm
	return clip


func brew() -> void:
	if boiling or crew.mugs.visible: return
	boiling = true
	heat = 0.


func _process(dt: float) -> void:
	var game = crew.game
	clock += dt
	var lag: Vector3 = game.marge.seat_offset
	var target := Vector2(lag.z,-lag.x)*2.6
	velocity += ((target-swing)*32.-velocity*3.8)*minf(dt,.05)
	swing = (swing+velocity*minf(dt,.05)).limit_length(.31)
	lantern.rotation = Vector3(swing.x,0,swing.y)
	var inside: bool = game.player.mode in [game.player.Mode.SEAT,game.player.Mode.RIG]
	bounce.visible = inside
	lantern.visible = inside or game.player.mode==game.player.Mode.WORLD
	bounce.light_energy = .93-.47*game.night.night
	light.light_energy = (.61+game.night.night*.77)*(1.+.026*sin(clock*12.)+.019*sin(clock*17.))
	if not boiling and heat<=0.: return
	if game.director.beat=="end":
		whistle.stop()
		steam.hide()
		heat = 0.
		boiling = false
		return
	var previous := heat
	heat += dt
	if previous<.35 and heat>=.35: steam.show()
	vapour.set_shader_parameter("strength",smoothstep(.35,1.4,heat)*(1.-smoothstep(3.,8.,heat)))
	if previous<1.65 and heat>=1.65 and whistle.stream and not game.hud.talking(): whistle.play()
	if boiling and heat>=3.:
		boiling = false
		crew.mugs.show()
		game.sound.cue("bolt")
		if not game.hud.talking() and game.director.beat not in ["chase","crossing"]:
			game.hud.caption("DOT","That smells like June's coffee. Leave mine on the stove.")
	if heat>8.:
		steam.hide()
		heat = 0.
