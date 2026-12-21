extends Node3D
const Route := preload("res://game/world/route.gd")
const Cast := preload("res://assets/voices/cast.gd")
const Z := Route.LAST_STOP_Z
const PHONE := Vector3(3.24,1.53,-.91)
const RADIO := Vector3(-2.9,1.47,-1.)
const CAN := Vector3(-10.62,.66,11.38)
var model := preload("res://game/demo/station_model.gd").new()
var game
var seen := {}
var entered := false
var ringing := false
var ring_time := 0.
var ringer := AudioStreamPlayer3D.new()
var chime := AudioStreamPlayer3D.new()
var route_start := 0.
var warned := false
var fuel_taken := false


func setup(scene) -> void:
	game = scene
	route_start = game.marge.position.z
	position = Route.point(Z)+Vector3.RIGHT*23.
	add_child(model)
	model.build(game)
	_register("payphone",PHONE,"Answer the phone")
	_register("fuel_can",CAN,"Take the fuel can")
	_register("pie",model.PIE,"Check the pie")
	_register("forecast",RADIO,"Listen to tomorrow's forecast")
	game.player.interacted.connect(_use)
	for speaker in [ringer,chime]:
		add_child(speaker)
		speaker.unit_size = 4.
		speaker.max_distance = 19.
		speaker.volume_db = -12.
	ringer.position = PHONE
	chime.position = Vector3(0,2.74,4.)
	if not game.sound.silent:
		ringer.stream = _bell(true)
		chime.stream = _bell(false)


func _register(id: String,at: Vector3,prompt: String) -> void:
	game.player.interactables.append({"id":id,"frame":"world","pos":to_global(at),"radius":.68,"reach":2.45,"modes":["WORLD"],"prompt":prompt})


func _bell(phone: bool) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 24000
	var samples := PackedByteArray()
	samples.resize(48000)
	for i in 24000:
		var t := float(i)/24000.
		var v := 0.
		for hit in (10 if phone else 2):
			var age := t-hit*(.068 if phone else .117)
			if age<0.: break
			var a := TAU*age*((937. if phone else 1350.)+float(hit%2)*133.)
			v += (.32*sin(a)+.14*sin(a*2.34)+.066*sin(a*4.1))*exp(-age*(17. if phone else 6.))
		samples.encode_s16(i*2,int(28000.*clampf(v,-1.,1.)))
	clip.data = samples
	return clip


func say(id: String) -> void:
	game.hud.say(id.get_slice("_",0).to_upper(),Cast.TAKES.find_key(id))


func _use(id: String) -> void:
	var d = game.director
	if id=="fuel_can" and not fuel_taken:
		fuel_taken = true
		model.can.hide()
		d.facts["gas"] = true
		game.marge.fuel = minf(100.,game.marge.fuel+30.)
		game.hud.hint("Fuel topped up   /   %d%%" % roundi(game.marge.fuel))
		game.sound.attached(self,CAN,"bolt",-14.,1.)
		game.player.interactables = game.player.interactables.filter(func(it):return it.id!="fuel_can")
	if id=="pie":
		game.hud.hint("The pie is still warm.",3.)
	if id=="forecast":
		if not game.hud.talking(): say("weather_96")
		else: game.hud.hint("The station radio is playing.",1.5)
	if id=="payphone" and not d.facts.has("phone") and entered:
		# Picking up cuts the weather bulletin, not the phone conversation.
		if game.hud.current_who=="WEATHER": game.hud.clear_lines()
		d.facts["phone"] = "answered"
		_stop_ring()
		game.player.interactables = game.player.interactables.filter(func(it):return it.id!="payphone")
		game.sound.attached(self,PHONE,"relay",-18.,1.)
		var lift := create_tween()
		lift.tween_property(model.handset,"position",PHONE+Vector3(.11,.23,.45),.4)
		say("caller_97")
		say("caller_98")
		d.hud.objective("Return to Marge   /   Follow Route Nine")
		await game.hud.lines_done
		create_tween().tween_property(model.handset,"position",model.rest,.35)
		if d.beat=="route": say("dot_99")


func _stop_ring() -> void:
	ringing = false
	model.bulb.hide()
	model.handset.rotation.z = 0.
	ringer.stop()


func _inside(dt: float) -> void:
	var p = game.player
	var here := to_local(p.global_position)
	var inside: bool = p.mode==p.Mode.WORLD and absf(here.x)<6. and absf(here.z)<4.
	if not entered and inside:
		entered = true
		if chime.stream: chime.play()
		say("weather_96")
		ringing = true
		game.hud.objective("Answer the phone or leave it ringing")
	if not ringing: return
	if not inside and (here.z>7. or absf(here.x)>8. or p.mode!=p.Mode.WORLD):
		game.director.facts["phone"] = "ignored"
		_stop_ring()
		game.player.interactables = game.player.interactables.filter(func(it):return it.id!="payphone")
		game.hud.objective("Return to Marge   /   Follow Route Nine")
		say("dot_100")
		return
	ring_time -= dt
	if ring_time<=0.:
		ring_time = 3.3
		if ringer.stream: ringer.play()
	var sounding := ring_time>2.57
	model.bulb.visible = sounding
	model.handset.rotation.z = .048*sin(ring_time*67.) if sounding else 0.


func _physics_process(dt: float) -> void:
	var d = game.director
	var m = game.marge
	var z: float = m.position.z
	model.visible = absf(z-Z)<570. or game.player.mode==game.player.Mode.WORLD
	if d.beat!="route" or d._failing: return
	if z<Z+40. and z>Z-40. and game.player.mode==game.player.Mode.WORLD and not seen.has("outside"):
		seen.outside = true
		game.hud.objective("Walk under OPEN   /   Fuel can beside the pump")
	if absf(z-Z)<180. or ringing or game.player.mode==game.player.Mode.WORLD:
		_inside(dt)
		if not entered and game.player.mode==game.player.Mode.WORLD and game.player.global_position.distance_to(position)<18. and not seen.has("dog"):
			seen.dog = true
			game.sound.growl()
			say("dot_95")
			game.keepsakes.listening = 3.
			game.keepsakes.startled_side = 1.
	if route_start<Z-70.: return
	if z<Z+149. and z>Z-40. and not warned:
		warned = true
		say("dot_94")
		game.hud.objective("Last Stop   /   Park by the pumps or drive on")
		game.hud.hint("Brake to a stop, stand up and follow EXIT to the rear door.",7.)
	if warned and not seen.has("park") and absf(z-Z)<36. and absf(m.speed)<.5:
		seen.park = true
		game.hud.objective("Take the rear exit   /   Enter beneath OPEN")
		if not fuel_taken: say("dot_110")
	if z<Z-65. and not seen.has("left"):
		seen.left = true
		if not d.facts.has("phone"): d.facts.phone = "passed"
		game.hud.objective("Drive Route Nine to the Ribs")
	if game.hud.talking() or game.hud.asking() or game.player.frozen: return
	if not entered and not seen.has("pie") and game.player.mode==game.player.Mode.WORLD:
		var pos := to_local(game.player.global_position)
		if pos.z>4. and pos.distance_to(model.PIE)<8. and game.camera.is_position_in_frustum(to_global(model.PIE)):
			seen.pie = true
			say("dot_111")
			return
	for cue in [[Z+1120.,"dot_93"],[Z-540.,"dot_107"],[820.,"dot_108"]]:
		if z<cue[0] and z>cue[0]-80. and not seen.has(cue[1]):
			seen[cue[1]] = true
			say(cue[1])
			break
