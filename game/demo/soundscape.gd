extends Node

var silent := DisplayServer.get_name() == "headless"
var music := {}
var game
var loops := {}
var bank := {}
var step := 0.0
var hush := 0.0
var gear := 0
var shift := 0.0
var breath := 0.0
var last_voice := ""
var carrier := AudioStreamPlayer.new()
var tuned := false
var last_light := false
var cool := 0.0


func setup(scene: Node) -> void:
	game = scene
	add_child(carrier)
	if not silent and (AudioServer.get_bus_effect_count(0) == 0 or not (AudioServer.get_bus_effect(0,0) is AudioEffectHardLimiter)):
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(0,limiter,0)
	for file in ["throw","pierce","ruin","ratchet","scritch","growl","load","pressure","air","cab","tape","bunk","counter","diesel","tyres","pines","pursuit","van","hit","start","seam","crash","static","relay","step","knock","bolt","horn"]:
		bank[file] = load("res://assets/foley/" + file + ".wav")
	for id in ["impact_metal_heavy_000","impact_metal_heavy_003","impact_wood_heavy_001","impact_metal_light_002","footstep_wood_001","footstep_wood_003"]:
		bank[id] = load("res://assets/impact/" + id + ".ogg")
	if silent:
		set_process(false)
		return
	for id in ["load","diesel","tyres","pines","pursuit","van"]:
		var clip: AudioStreamWAV = bank[id]
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = int(clip.get_length()*clip.mix_rate)
		var voice
		if id == "van":
			voice = AudioStreamPlayer3D.new()
			game.director._van.add_child(voice)
			voice.unit_size = 9
			voice.max_distance = 120
			voice.volume_db = -14
		else:
			voice = AudioStreamPlayer.new()
			add_child(voice)
			voice.volume_db = -60
		voice.stream = clip
		voice.play()
		loops[id] = voice
	# A second, slower diesel remains audible if you pull up and leave the cab.
	var idle := AudioStreamPlayer3D.new()
	game.inspection.patrol.add_child(idle)
	idle.stream = bank.diesel
	idle.pitch_scale = .69
	idle.max_distance = 48.
	idle.unit_size = 5.
	idle.volume_db = -11.
	idle.play()
	loops["patrol"] = idle
	for title in ["Desert Fox Underscore","Guerilla Tactics","Ice and Snow"]:
		var track := AudioStreamPlayer.new()
		track.stream = load("res://assets/score/"+title+".mp3")
		track.stream.loop = true
		track.volume_db = -70
		add_child(track)
		music[title] = track
	game.gun.fired.connect(_launch)
	game.gun.latched.connect(func(): _layer("ratchet",-13,randf_range(.93,1.05)))
	game.hud.speaking.connect(_speaker)
	# A quiet, irregular narrow-band receiver hiss follows the actual audio.
	var rng := RandomNumberGenerator.new()
	rng.seed = 441
	var data := PackedByteArray()
	data.resize(96000)
	var slow := 0.
	var fast := 0.
	for i in 48000:
		fast += .72*(rng.randf_range(-1.,1.)-fast)
		slow += .21*(fast-slow)
		var pop := rng.randf_range(-.6,.6) if rng.randf()<.001 else 0.
		data.encode_s16(2*i,int((fast-slow+pop)*11500.))
	var air := AudioStreamWAV.new()
	air.mix_rate = 16000
	air.format = AudioStreamWAV.FORMAT_16_BITS
	air.data = data
	air.loop_mode = AudioStreamWAV.LOOP_FORWARD
	air.loop_end = 48000
	carrier.stream = air
	carrier.volume_db = -70.
	game.gun.hit.connect(func(): _layer("pierce",-9,randf_range(.88,1.08)))
	game.pickers.destroyed_at.connect(_destroy)
	game.pickers.rammed.connect(func(_n): cue("crash"))
	game.night.struck.connect(func(_n): cue("crash"))
	game.marge.crashed.connect(func(_n): cue("crash"))
	game.player.interacted.connect(func(id):
		if id in ["door_in","door_out","leave_seat","seat","turret","hatch"]:
			_layer("impact_wood_heavy_001",-10,.76)
		else:
			cue("relay"))


func cue(id: String) -> void:
	if silent: return
	if id == "crash":
		if cool > 0: return
		cool = 0.4
		_layer("impact_metal_heavy_000",-5,.66)
	if id == "seam": hush = 4
	var v := AudioStreamPlayer.new()
	add_child(v)
	v.stream = bank[id]
	v.pitch_scale = randf_range(0.95,1.05)
	v.volume_db = -6.0 + float({"step":-19,"relay":-17,"static":-19,"horn":-14,"hit":-11,"bolt":-8}.get(id,-10))
	v.finished.connect(v.queue_free)
	v.play()


func _process(delta: float) -> void:
	var m: Node = game.marge
	var speed := absf(m.speed)
	var cab: bool = (game.player.mode == 2 and game.player.global_position.y < -996) or (game.player.mode == 0 and not game.player.exterior)
	var muffled := 5 if cab else 0
	cool -= delta
	hush = maxf(0,hush-delta)
	var on_air: bool = game.hud.current_who=="JUNE" and game.hud.speech.playing
	if on_air and not tuned:
		carrier.play()
		carrier.volume_db = -15.
		tuned = true
	if tuned:
		var live: bool = game.hud.active_line.get("live",false)
		var db := (-21. if live else -25.) if on_air else -70.
		carrier.volume_db = move_toward(carrier.volume_db,db,delta*118.)
		if not on_air and carrier.volume_db<=-69.:
			carrier.stop()
			tuned = false
	var dialogue: bool = game.hud.speech.playing or (game.hud.talking() and game.hud.waiting_for_voice)
	breath = move_toward(breath,1.0 if dialogue else 0.0,delta*(17.0 if dialogue else 1.5))
	var duck := minf(1,hush)*18 + breath*11.0
	_score(delta)
	shift = m.shift_left
	if gear != m.gear:
		var rising: bool = m.gear>gear
		gear = m.gear
		_layer("impact_wood_heavy_001",-18,.51+.045*gear)
		_layer("impact_metal_light_002",-24,.73 if rising else .5)
	var pulling := clampf(m.power,0,1)
	var dropout: float = game.director.interference * maxf(0.,sin(m.position.z*1.6))
	duck += dropout*12.
	if game.director.beat=="crossing" and hush>3.15:
		duck += 32.
	var rpm := .84 - dropout*.26 + maxf(0,speed-gear*5.2)*.105 + pulling*.26
	loops.diesel.pitch_scale = lerpf(loops.diesel.pitch_scale,rpm,1-exp(-6*delta))
	loops.load.pitch_scale = loops.diesel.pitch_scale*.996
	loops.load.volume_db = -28 + 17*pulling - duck - shift*26
	loops.diesel.volume_db = -14.0 + minf(speed,16)*.18 - duck - shift*14
	if game.director.beat == "intro" and game.director.cold_start:
		loops.load.volume_db = -80
		loops.diesel.volume_db = -80
	var squall := 1.0-smoothstep(12.,75.,absf(game.camera.global_position.z-323.))
	loops.patrol.volume_db = -11.-duck
	loops.van.volume_db = -14.-breath*10.
	loops.tyres.pitch_scale = .97+.012*speed-.23*m.snow_cover+.13*m.loose
	loops.tyres.volume_db = -43.0 + (5.*m.loose-3.*m.snow_cover)*smoothstep(.5,5.,speed) + minf(19,speed*1.55) + absf(m._side_speed)*5.0 - duck
	loops.pines.volume_db = -35 + 15*game.night.night + 11.*squall - muffled - duck
	loops.pursuit.volume_db = move_toward(loops.pursuit.volume_db,-18.0-muffled-breath*9. if game.director.beat=="chase" and game.pickers.alive()>0 else -65.0,delta*26)
	if last_light != m.lights_on:
		last_light = m.lights_on
		cue("relay")
	if Input.is_action_just_pressed("horn"): cue("horn")
	if game.player.mode in [2,3] and game.player.is_on_floor():
		step += game.player.velocity.length()*delta
		if step > 1.65:
			step = 0
			_layer(["footstep_wood_001","footstep_wood_003"].pick_random(),-15,randf_range(.78,.97))

func stop_all() -> void:
	set_process(false)
	for voice in loops.values():
		voice.stop()
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
	silent = true



func _layer(id: String, db: float, pitch: float) -> void:
	if silent: return
	var voice := AudioStreamPlayer.new()
	voice.stream = bank[id]
	voice.volume_db = db
	voice.pitch_scale = pitch
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


func growl() -> void:
	if silent: return
	var dog := AudioStreamPlayer3D.new()
	game.biscuit.add_child(dog)
	dog.stream = bank.growl
	dog.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	dog.volume_db = -7.
	dog.finished.connect(dog.queue_free)
	dog.play()


func _launch() -> void:
	_layer("throw",-5.-breath*3.,randf_range(.94,1.035))
	_layer("impact_metal_heavy_000",-14.,.71)


func _destroy(at: Vector3) -> void:
	if silent: return
	var wreck := AudioStreamPlayer3D.new()
	add_child(wreck)
	wreck.global_position = at
	wreck.stream = bank.ruin
	wreck.unit_size = 18.
	wreck.max_db = -4.
	wreck.volume_db = -4.-breath*4.
	wreck.pitch_scale = randf_range(.83,1.08)
	wreck.finished.connect(wreck.queue_free)
	wreck.play()



func _speaker(who: String) -> void:
	if who in ["TRANSMISSION","BULL","SNARE","KITE"]: cue("static")
	if game.hud.menu.voices:
		breath = 1
		if who == "JUNE" and last_voice != who and not game.hud.active_line.get("live",false):
			_layer("tape",-24,1)
		last_voice = who
		return
	breath = 1
	if who == last_voice and who != "TRANSMISSION": return
	last_voice = who
	var id: String = {"DOT":"cab","JUNE":"tape","WALLY":"counter","WREN":"bunk"}.get(who,"static")
	_layer(id,-15 if id!="static" else -23,1)



func _score(delta: float) -> void:
	var title := "Desert Fox Underscore"
	match game.director.beat:
		"intro","crossing","end": title = ""
		"chase": title = "Guerilla Tactics"
		"frostwood","to_end": title = "Ice and Snow"
	# Let the chimes and the false Echo have the foreground.
	var level: float = game.hud.menu.music*.01
	if game.director.beat == "wally_near": level *= .26
	if game.director.quiet_left > 0.: level *= .18
	if game.hud.current_who == "TRANSMISSION" and game.hud.talking(): level *= .18
	for key in music:
		var track: AudioStreamPlayer = music[key]
		var active: bool = title == key and level > 0
		if active and not track.playing: track.play()
		if not track.playing: continue
		var target := linear_to_db(maxf(.0001,level)) - 13.0 - breath*13.0 if active else -70.0
		track.volume_db = move_toward(track.volume_db,target,delta*(36 if active else 54))
		if not active and track.volume_db <= -69.9: track.stop()
