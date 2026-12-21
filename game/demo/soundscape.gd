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
const ENGINE := Vector3(0,1.16,-3.72)
const DECK := Vector3(0,2.24,-4.10)
const RADIO := Vector3(-.84,3.16,-2.06)
const BUNK := Vector3(.82,2.46,3.6)
const TRUCK_SOURCES := {
	"load":ENGINE, "diesel":ENGINE, "tyres":Vector3(0,.57,1.65),
	"horn":Vector3(.22,3.46,-4.2), "start":ENGINE, "knock":BUNK,
	"bunk":BUNK, "tape":DECK, "static":RADIO, "air":Vector3(0,.8,1.),
}
var carrier := AudioStreamPlayer3D.new()
var transients: Array[AudioStreamPlayer3D] = []
var tuned := false
var last_light := false
var cool := 0.0


func setup(scene: Node) -> void:
	game = scene
	game.marge.body.add_child(carrier)
	carrier.position = DECK
	carrier.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	carrier.panning_strength = .55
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
		if id == "pursuit": continue # Each buggy owns a separate playhead.
		var voice
		if TRUCK_SOURCES.has(id):
			voice = _source(game.marge.body,TRUCK_SOURCES[id],7.,.54)
			voice.volume_db = -60.
		elif id == "van":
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
	_drivetrain()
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
	_instrument()
	game.gun.fired.connect(_launch)
	game.gun.latched.connect(func(): attached(game.marge.turret.get_node("TurretMesh"),Vector3(0,.86,0),"ratchet",-13,randf_range(.93,1.05)))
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
	game.gun.pierced.connect(func(at: Vector3): world_cue("pierce",at,-8.,randf_range(.88,1.08),25.))
	game.pickers.destroyed_at.connect(_destroy)
	game.pickers.impact_at.connect(_crash)
	game.pickers.winding_up.connect(func(car): attached(car,Vector3.UP*1.5,"horn",-9.,.71))
	game.pickers.raid.launched.connect(func(at: Vector3): world_cue("throw",at,-11.,1.24,17.))
	game.pickers.raid.hooked.connect(func(offset: Vector3): attached(game.marge.body,offset,"impact_metal_heavy_003",-8.,.88))
	game.night.strike_at.connect(_crash)
	game.marge.collision_at.connect(_crash)
	game.night.footfall.connect(_footfall)
	game.player.interacted.connect(func(id):
		if id in ["door_in","door_out","leave_seat","seat","turret","hatch"]:
			_layer("impact_wood_heavy_001",-10,.76)
		else:
			cue("relay"))


func cue(id: String) -> void:
	if silent: return
	if TRUCK_SOURCES.has(id):
		var level := float({"horn":-18,"static":-22}.get(id,-15))
		attached(game.marge.body,TRUCK_SOURCES[id],id,level,randf_range(.95,1.05))
		return
	if id == "seam": hush = 4
	var v := AudioStreamPlayer.new()
	add_child(v)
	v.stream = bank[id]
	v.pitch_scale = randf_range(0.95,1.05)
	v.volume_db = -6.0 + float({"step":-19,"relay":-17,"hit":-11,"bolt":-8}.get(id,-10))
	v.finished.connect(v.queue_free)
	v.play()


# Keep close sources at their mixed level. Beyond unit_size the 3D
# player rolls off with distance from the active camera, including on foot.
func _source(parent: Node, offset: Vector3, reach: float, pan := 1.) -> AudioStreamPlayer3D:
	var v := AudioStreamPlayer3D.new()
	v.unit_size = reach
	v.max_db = 0.
	v.panning_strength = pan
	v.position = offset
	parent.add_child(v)
	return v


func attached(parent: Node3D, offset: Vector3, id: String, db: float, pitch: float) -> void:
	if silent: return
	_play_once(_source(parent,offset,7.),id,db,pitch)


func world_cue(id: String, at: Vector3, db: float, pitch: float, reach := 8.) -> void:
	if silent: return
	# The soundscape is a plain Node, so its 3D children use world coordinates.
	_play_once(_source(self,at,reach),id,db,pitch)


func _play_once(v: AudioStreamPlayer3D, id: String, db: float, pitch: float) -> void:
	transients.append(v)
	v.tree_exiting.connect(func(): transients.erase(v),CONNECT_ONE_SHOT)
	v.stream = bank[id]
	v.volume_db = db
	v.pitch_scale = pitch
	v.finished.connect(v.queue_free)
	v.play()


func _crash(at: Vector3) -> void:
	if silent or cool>0.: return
	cool = .35
	world_cue("impact_metal_heavy_000",at,-5.,.66,10.)
	world_cue("crash",at,-14.,randf_range(.95,1.05),10.)
	# Secondary clatter comes from the struck side of the cabin.
	var frame: Node3D = game.marge.body
	var local := frame.to_local(at)
	var point := Vector3(clampf(local.x,-1.17,1.17),2.75,clampf(local.z,-3.7,6.))
	await get_tree().create_timer(.14,false).timeout
	if is_processing(): attached(frame,point,"impact_metal_light_002",-13.-breath*5.,randf_range(.64,.82))


func _footfall(at: Vector3) -> void:
	if silent or game.camera.global_position.distance_squared_to(at)>85.*85.: return
	# Only the contact frame produces a step. Frozen legs are silent.
	world_cue("hit",at,-12.-breath*6.,randf_range(.62,.76),13.)
	world_cue("step",at,-15.-breath*6.,randf_range(.53,.68),15.)


func _engines(dt: float, muffled: float) -> void:
	for b: Dictionary in game.pickers.buggies:
		var engine: AudioStreamPlayer3D = b.get("motor")
		if b.state=="wreck":
			if engine and engine.playing: engine.stop()
			continue
		if not engine:
			engine = _source(b.node,Vector3(0,.8,0),10.,1.1)
			b.motor = engine
			engine.stream = bank.pursuit
			engine.volume_db = -65.
			engine.max_distance = 110.
			engine.play(fposmod(absf(b.pos.z)*.173,engine.stream.get_length()))
		var fast := clampf(absf(b.speed)/27.,0.,1.)
		var tone := .69 if b.get("rook",false) else .77+.085*int(b.kind)
		engine.pitch_scale = lerpf(engine.pitch_scale,tone+.29*fast+(.15 if b.state=="ram" else 0.),1.-exp(-5.*dt))
		var level := -22. + 4.*fast - muffled - breath*12.
		if b.state=="ram": level += 4.
		if b.state=="brake": level -= 13.
		if game.director.beat!="chase": level = -68.
		engine.volume_db = move_toward(engine.volume_db,level,dt*60.)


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
	var duck := minf(1,hush)*18 + breath*11.0 + minf(1.,game.woods.hush)*9.
	_score(delta)
	_play_notes(delta)
	shift = m.shift_left
	if gear != m.gear:
		var rising: bool = m.gear>gear
		gear = m.gear
		_layer("impact_wood_heavy_001",-18,.51+.045*gear)
		_layer("impact_metal_light_002",-24,.73 if rising else .5)
	var pulling := clampf(m.power+maxf(0.,m.grade)*2.2,0,1.2)
	var dropout: float = game.director.interference * maxf(0.,sin(m.position.z*1.6))
	duck += dropout*12.
	if game.director.beat=="crossing" and hush>2.45:
		duck += 32.
	var rpm := .84 - dropout*.26 + maxf(0,speed-gear*5.2)*.105 + pulling*.26
	loops.diesel.pitch_scale = lerpf(loops.diesel.pitch_scale,rpm,1-exp(-6*delta))
	loops.load.pitch_scale = loops.diesel.pitch_scale*.996
	loops.load.volume_db = -28 + 17*pulling - duck - shift*26
	if game.engine_life.cold>0.:
		loops.diesel.pitch_scale = .42+.076*sin(game.engine_life.cold*32.)
		loops.load.volume_db -= 19.
	elif game.engine_life.hot:
		loops.diesel.pitch_scale *= 1.+.033*sin(game.run.elapsed*23.)
	loops.diesel.volume_db = -14.0 + minf(speed,16)*.18 - duck - shift*14
	if m.camping or (game.director.beat == "intro" and game.director.cold_start):
		loops.load.volume_db = -80
		loops.diesel.volume_db = -80
	var squall := 1.0-smoothstep(12.,75.,absf(game.camera.global_position.z-323.))
	loops.patrol.volume_db = -11.-duck
	loops.van.volume_db = -14.-breath*10.-minf(1.,hush)*34.
	loops.tyres.pitch_scale = .97+.012*speed-.23*m.snow_cover+.13*m.loose
	loops.tyres.volume_db = -43.0 + (5.*m.loose-3.*m.snow_cover)*smoothstep(.5,5.,speed) + minf(19,speed*1.55) + absf(m._side_speed)*5.0 - duck
	loops.pines.volume_db = -35 + 15*game.night.night + 11.*squall - muffled - duck
	_mechanics(delta,pulling,rpm,duck,cab)
	_engines(delta,muffled)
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
	carrier.stop()
	for v in transients.duplicate():
		v.stop()
		v.queue_free()
	for b in game.pickers.buggies:
		if b.has("motor"): b.motor.stop()
	for voice in loops.values():
		voice.stop()
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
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
	attached(game.biscuit,Vector3.UP*.45,"growl",-7.,1.)


func _launch() -> void:
	if silent: return
	_reel()
	attached(game.marge.turret.get_node("TurretMesh"),Vector3(0,.86,-2.45),"throw",-5.-breath*3.,randf_range(.94,1.035))
	_layer("impact_metal_heavy_000",-14.,.71)


func _reel() -> void:
	var frame: Node3D = game.marge.turret
	attached(frame,Vector3.UP*.86,"pressure",-17.,1.37)
	await get_tree().create_timer(.16,false).timeout
	if silent: return
	attached(frame,Vector3.UP*.76,"ratchet",-15.,1.16)
	await get_tree().create_timer(.25,false).timeout
	if not silent: attached(frame,Vector3.UP*.74,"impact_metal_light_002",-17.,.71)

func _destroy(at: Vector3) -> void:
	if silent: return
	world_cue("ruin",at,-6.-breath*4.,randf_range(.83,1.08),18.)
	await get_tree().create_timer(.37,false).timeout
	if silent: return
	world_cue("impact_metal_heavy_003",at,-12.-breath*5.,.56,12.)
	world_cue("air",at,-19.,.61,9.)



func _speaker(who: String) -> void:
	_motif(who)
	if who in ["TRANSMISSION","ROOK","BULL","SNARE","KITE"]: cue("static")
	if game.hud.menu.voices:
		breath = 1
		if who == "JUNE" and last_voice != who and not game.hud.active_line.get("live",false):
			attached(game.marge.body,DECK,"tape",-24,1)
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
	if game.woods.hush>0.: level *= .025
	if game.marge.camping or not phrase.is_empty(): level *= .36
	if game.director.beat=="chase":
		if game.pickers.recalled: level *= .28
		elif not game.pickers.threat.is_empty(): level *= .57
	if game.director.beat=="to_end" and not game.marge.lights_on: level *= .37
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

# One damped steel tine, played with sympathetic strings. The radio phrase
# borrows June's opening two notes, then resolves a semitone too high.
var tine: AudioStreamWAV
var phrase: Array = []
var note_wait := 0.
var phrase_time := 0.
var music_seen := {}
var pedal: AudioStreamPlayer
const THEMES := {
	"HOME":[[0,.67],[7,.66],[4,.94],[-5,.77],[0,1.]],
	"FROST":[[-12,.83],[-5,.91],[-9,1.12]],
	"BEACON":[[0,.49],[7,.72],[4,.66],[-5,.38],[2,.38],[0,1.4]],
	"DEPART":[[-12,.44],[-5,.22],[0,.68],[4,.44],[7,.89],[2,.22],[4,.22],[0,1.3]],
	"JUNE":[[0,.47],[7,.72],[4,.91],[-5,.4]],
	"DOT":[[-12,.21],[-5,.21],[-2,.49],[0,.33]],
	"WREN":[[12,.19],[14,.37],[7,.28],[11,.61],[12,.42]],
	"TRANSMISSION":[[0,.47],[7,.72],[5,.91],[1,.4]]}

func _instrument() -> void:
	tine = AudioStreamWAV.new()
	tine.format = AudioStreamWAV.FORMAT_16_BITS
	tine.mix_rate = 24000
	var pcm := PackedByteArray()
	pcm.resize(96000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3904
	for i in 48000:
		var t := i/24000.
		var a := TAU*293.665*t
		var env := smoothstep(0.,.006,t)*(1.-smoothstep(1.45,2.,t))
		var body := .34*sin(a)*exp(-2.7*t)+.19*sin(1.0027*a)*exp(-2.1*t)
		var ping := .12*sin(2.007*a)*exp(-5.*t)+.067*sin(4.13*a)*exp(-9.*t)
		var strike := rng.randf_range(-.035,.035)*exp(-102.*t)
		pcm.encode_s16(i*2,int(32760.*env*(body+ping+strike)))
	tine.data = pcm
	pedal = AudioStreamPlayer.new()
	pedal.stream = tine
	pedal.pitch_scale = .5
	add_child(pedal)

func _motif(who: String) -> void:
	if silent or not THEMES.has(who) or music_seen.has(who) or game.hud.menu.music<=0: return
	if who=="WREN" and not game.hud.wren_known: return
	if game.director.beat=="chase" or (game.director.beat=="end" and who not in ["BEACON","HOME"]): return
	if not phrase.is_empty() and who!="TRANSMISSION": return
	music_seen[who] = true
	phrase = THEMES[who].duplicate()
	note_wait = .38
	phrase_time = 0.

func _play_notes(dt: float) -> void:
	if phrase.is_empty(): return
	if game.director.beat=="chase" or game.hud.menu.music<=0:
		phrase.clear()
		return
	note_wait -= dt
	if note_wait>0.: return
	var item: Array = phrase.pop_front()
	var gain := linear_to_db(maxf(.001,game.hud.menu.music*.01))-12.-breath*5.
	if phrase_time==0.:
		pedal.volume_db = gain-5.
		pedal.play()
	var note := AudioStreamPlayer.new()
	note.stream = tine
	note.pitch_scale = pow(2.,item[0]/12.)
	note.volume_db = gain
	add_child(note)
	note.finished.connect(note.queue_free)
	note.play()
	note_wait += item[1]
	phrase_time += item[1]

var spool := 0.
var chain_wait := 0.
var last_load := 0.
var cab_air := 0.
func _drivetrain() -> void:
	# Periodic harmonics keep these two mechanical beds seamless at varying RPM.
	for id in ["turbine","tailpipe"]:
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = 24000
		var data := PackedByteArray()
		data.resize(48000)
		for i in 24000:
			var t := TAU*i/24000.
			var s:float
			if id=="tailpipe":
				var pulse := t*46.+.091*sin(t*7.)+.06*sin(t*5.)
				s = (.51*sin(pulse)+.28*sin(2.*pulse+.7)+.151*sin(3.*pulse)+.057*sin(6.*pulse+.96))*(.83+.14*cos(23.*t))
			else:
				var blade := t*371.+.4*sin(t*19.)+.53*sin(t*4.)
				s = (.28*sin(blade)+.1*sin(blade*2.)+.06*sin(395.*t))*(.75+.15*cos(13.*t))
			data.encode_s16(i*2,roundi(s*31000.))
		wav.data = data
		wav.loop_end = 24000
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		var v := _source(game.marge.body,ENGINE if id=="turbine" else Vector3(-1.21,.66,6.54),6.,.7)
		v.stream = wav
		v.volume_db = -80.
		v.play()
		loops[id] = v

func _mechanics(dt:float,pull:float,rpm:float,duck:float,cab:bool) -> void:
	var m = game.marge
	var running:bool = not m.camping and game.director.beat not in ["intro","end"]
	var speed:float = absf(m.speed)
	spool = lerpf(spool,clampf(pull*.74+speed*.013,0.,1.) if running else 0.,1.-exp(-dt*2.9))
	loops.turbine.pitch_scale = .55+spool*1.71
	loops.turbine.volume_db = -63.+spool*31.-duck if running else -80.
	loops.tailpipe.pitch_scale = lerpf(loops.tailpipe.pitch_scale,clampf(rpm,.67,1.83),1.-exp(-dt*6.))
	loops.tailpipe.volume_db = -21.+pull*5.-duck-(6. if cab else 0.) if running else -80.
	chain_wait -= dt
	if last_load>.78 and pull<.26 and spool>.47 and running:
		attached(m.body,ENGINE,"pressure",-23.-duck,.76+spool*.38)
	last_load = pull
	if running and speed>5. and chain_wait<=0. and (m.loose>.25 or not m.broken.is_empty()):
		chain_wait = (.46+fposmod(speed,.41))/(1.+.1*m.broken.size())
		attached(m.body,Vector3(1.04,1.66,3.7),"impact_metal_light_002",-23.-duck,.68+.12*sin(speed))
	cab_air = move_toward(cab_air,minf(1.,speed/20.) if cab and m.hull<64. else 0.,dt*2.)
	loops.pines.volume_db += cab_air*10.
	if game.memories.below:
		loops.pines.volume_db = -53.
		loops.patrol.volume_db = -80.

func _exit_tree() -> void:
	for source in loops.values():
		if is_instance_valid(source):
			source.stop()
			source.stream = null
	loops.clear()
