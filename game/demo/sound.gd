extends Node
## All of the demo's sound, made in code: nothing recorded, nothing
## AI-generated.
##
## A bed that never stops is synthesised sample by sample into an
## AudioStreamGenerator: Old Marge's diesel (pitch from her speed, weight from
## the throttle), wind (loud on the roof, soft in the cabin), and radio static
## under June's Echoes. How loud each part is depends on where you are.
##
## One-shots are rendered into AudioStreamWAVs at startup: the horn, the
## harpoon gun, impacts, and the Stilts' footsteps (placed in the world).
## Wally's van plays his jingle, an original tune, on a loop you hear as you
## drive up to it.
##
## Set the references, add it to the tree, then call `setup()`.

const PlayerScript := preload("res://game/demo/player.gd")
const Proxy := preload("res://game/demo/cabin_proxy.gd")

const RATE := 22050.0
const JINGLE_RATE := 16000.0
## Wally's jingle: one note per beat (MIDI numbers, 0 holds the last note), and
## one bass note per bar of four beats.
const JINGLE_TEMPO := 0.4
const JINGLE_TUNE := [
	76, 79, 84, 79, 81, 79, 76, 0, 77, 81, 84, 81, 79, 0, 0, 0,
	76, 79, 84, 88, 86, 84, 81, 79, 77, 76, 74, 79, 72, 0, 0, 0,
]
const JINGLE_BASS := [48, 45, 41, 43, 48, 50, 43, 48]

var marge: Node3D
var player: Node3D
var hud: Node
var night: Node
var pickers: Node
var gun: Node
var director: Node

var _bed: AudioStreamPlayer
var _bed_pb: AudioStreamGeneratorPlayback
var _sfx := {}
var _pool: Array[AudioStreamPlayer] = []
var _steps: Array[AudioStreamPlayer3D] = []
var _jingle: AudioStreamPlayer3D
var _stilt_t: Array[float] = []
var _rng := RandomNumberGenerator.new()

# Synth state.
var _ph := 0.0
var _ph_sub := 0.0
var _freq := 30.0
var _e_lp := 0.0
var _w_lp := 0.0
var _w_lp2 := 0.0
var _r1 := 0.0
var _r2 := 0.0
var _eng := 0.0
var _wind := 0.0
var _static := 0.0
var _t_freq := 30.0
var _t_eng := 0.0
var _t_wind := 0.0
var _t_static := 0.0
var _clock := 0.0


func setup() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.15
	_bed = AudioStreamPlayer.new()
	_bed.stream = gen
	_bed.volume_db = -4.0
	add_child(_bed)
	_bed.play()
	_bed_pb = _bed.get_stream_playback() as AudioStreamGeneratorPlayback

	_sfx["horn"] = _wav(_render_horn())
	_sfx["harpoon"] = _wav(_render_harpoon())
	_sfx["impact"] = _wav(_render_impact())
	_sfx["thud"] = _wav(_render_thud())
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for i in 4:
		var p := AudioStreamPlayer3D.new()
		p.stream = _sfx["thud"]
		p.unit_size = 22.0
		p.max_distance = 180.0
		p.volume_db = 4.0
		add_child(p)
		_steps.append(p)
	for st: Dictionary in night.get("stilts"):
		_stilt_t.append(float(st["t"]))

	gun.connect("fired", func() -> void: play("harpoon", -2.0))
	pickers.connect("rammed", func(_d: float) -> void: play("impact", 0.0))
	night.connect("struck", func(_d: float) -> void:
		play("impact", 2.0)
		play("thud", 0.0))
	marge.connect("crashed", func(impact: float) -> void: play("impact", lerpf(-12.0, 0.0, clampf(impact / 12.0, 0.0, 1.0))))

	var van: Variant = director.get("_van")
	if van is Node3D:
		_jingle = AudioStreamPlayer3D.new()
		_jingle.stream = _wav(_render_jingle(), true, JINGLE_RATE)
		_jingle.unit_size = 14.0
		_jingle.max_distance = 220.0
		_jingle.volume_db = -3.0
		(van as Node3D).add_child(_jingle)
		_jingle.position = Vector3(0.0, 2.2, 0.0)
		_jingle.play()


## Play a one-shot by name, louder or softer in decibels.
func play(sfx: String, db := 0.0) -> void:
	for p in _pool:
		if not p.playing:
			p.stream = _sfx[sfx]
			p.volume_db = db
			p.pitch_scale = _rng.randf_range(0.94, 1.06)
			p.play()
			return


func horn() -> void:
	play("horn", -1.0)


func _process(delta: float) -> void:
	if _bed_pb == null:
		return
	_clock += delta
	_targets()
	_fill()
	_watch_stilts()


## Where you are decides what you hear: the cab, the cabin, the roof, outside.
func _targets() -> void:
	var speed := absf(float(marge.get("speed")))
	var load := absf(float(marge.get("throttle")))
	var s := clampf(speed / 22.0, 0.0, 1.0)
	_t_freq = 22.0 + speed * 2.3 + load * 7.0
	var mode := int(player.get("mode"))
	var on_roof := mode == PlayerScript.Mode.TURRET or (mode == PlayerScript.Mode.RIG and player.global_position.y - Proxy.ORIGIN.y > Proxy.ROOF - 0.5)
	if mode == PlayerScript.Mode.WORLD:
		var d := player.global_position.distance_to(marge.global_position)
		_t_eng = 0.75 / (1.0 + d / 7.0)
		_t_wind = 0.10
	elif on_roof:
		_t_eng = 0.42 + 0.2 * load
		_t_wind = 0.08 + 0.55 * s
	else:
		_t_eng = 0.3 + 0.2 * load
		_t_wind = 0.03 + 0.12 * s
	var spk: Variant = hud.get("current_speaker")
	_t_static = 0.10 if spk is String and spk == "JUNE" else 0.0


func _fill() -> void:
	var n := _bed_pb.get_frames_available()
	if n <= 0:
		return
	var frames := PackedVector2Array()
	frames.resize(n)
	var k := 1.0 / RATE
	var gust := 0.75 + 0.25 * sin(_clock * 0.7) * sin(_clock * 0.23 + 1.0)
	for i in n:
		_freq += (_t_freq - _freq) * 0.0006
		_eng += (_t_eng - _eng) * 0.0006
		_wind += (_t_wind - _wind) * 0.0004
		_static += (_t_static - _static) * 0.002
		_ph += _freq * k
		if _ph >= 1.0:
			_ph -= 1.0
		_ph_sub += _freq * 0.5 * k
		if _ph_sub >= 1.0:
			_ph_sub -= 1.0
		var noise := _rng.randf() * 2.0 - 1.0
		# Diesel: a sharp pulse on every firing, a growl an octave down.
		var x := exp(-_ph * 7.0) - 0.22 + 0.35 * sin(TAU * _ph_sub) + noise * 0.12
		_e_lp += 0.3 * (x - _e_lp)
		_w_lp += 0.05 * (noise - _w_lp)
		_w_lp2 += 0.02 * (_w_lp - _w_lp2)
		_r1 += 0.55 * (noise - _r1)
		_r2 += 0.1 * (_r1 - _r2)
		var crackle := (_rng.randf() * 2.0 - 1.0) * 0.9 if _rng.randf() < 0.002 else 0.0
		var v := _e_lp * _eng + (_w_lp - _w_lp2) * 5.0 * _wind * gust + ((_r1 - _r2) * 0.9 + crackle) * _static
		v = clampf(v, -1.0, 1.0)
		frames[i] = Vector2(v, v)
	_bed_pb.push_buffer(frames)


## A footstep each time a Stilt finishes a stride.
func _watch_stilts() -> void:
	var stilts: Array = night.get("stilts")
	for i in stilts.size():
		var st: Dictionary = stilts[i]
		var t: float = st["t"]
		if _stilt_t[i] < 1.0 and t >= 1.0:
			for p in _steps:
				if not p.playing:
					p.global_position = Vector3(st["pos"])
					p.pitch_scale = _rng.randf_range(0.85, 1.0)
					p.play()
					break
		_stilt_t[i] = t


func _wav(samples: PackedFloat32Array, loop := false, rate := RATE) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(rate)
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


## Two square waves a third apart, like an old truck's air horn.
func _render_horn() -> PackedFloat32Array:
	var n := int(RATE * 0.75)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := i / RATE
		var env := minf(t / 0.03, 1.0) * clampf((0.75 - t) / 0.12, 0.0, 1.0)
		var sq := signf(sin(TAU * 233.0 * t)) + signf(sin(TAU * 294.0 * t)) * 0.8
		lp += 0.18 * (sq - lp)
		out[i] = lp * 0.32 * env
	return out


## A heavy spring thunk, a short burst of air, and a ring of steel.
func _render_harpoon() -> PackedFloat32Array:
	var n := int(RATE * 0.55)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := i / RATE
		ph += lerpf(170.0, 45.0, minf(t / 0.18, 1.0)) / RATE
		var thunk := sin(TAU * ph) * exp(-t * 14.0)
		lp += 0.35 * ((_rng.randf() * 2.0 - 1.0) - lp)
		var air := lp * exp(-t * 40.0)
		var ring := sin(TAU * 640.0 * t) * exp(-t * 9.0) * 0.18 + sin(TAU * 1010.0 * t) * exp(-t * 12.0) * 0.1
		out[i] = (thunk * 0.7 + air * 0.5 + ring) * 0.8
	return out


## A crunch of metal: a low thump, gravelly noise and clanks that don't agree.
func _render_impact() -> PackedFloat32Array:
	var n := int(RATE * 0.7)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := i / RATE
		var thump := sin(TAU * 52.0 * t) * exp(-t * 9.0)
		lp += 0.25 * ((_rng.randf() * 2.0 - 1.0) - lp)
		var crunch := lp * exp(-t * 11.0)
		var clank := (sin(TAU * 340.0 * t) + sin(TAU * 517.0 * t) * 0.7 + sin(TAU * 793.0 * t) * 0.5) * exp(-t * 13.0) * 0.25
		out[i] = (thump * 0.8 + crunch * 0.7 + clank) * 0.6
	return out


## Something very big putting its foot down in the snow.
func _render_thud() -> PackedFloat32Array:
	var n := int(RATE * 0.9)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := i / RATE
		var body := sin(TAU * lerpf(48.0, 30.0, minf(t / 0.4, 1.0)) * t) * exp(-t * 5.0)
		lp += 0.05 * ((_rng.randf() * 2.0 - 1.0) - lp)
		var crunch := lp * 4.0 * exp(-t * 7.0)
		out[i] = (body * 0.9 + crunch * 0.4) * 0.85 * minf(t / 0.015, 1.0)
	return out


## Wally's jingle: a music-box tune off an old speaker, warbling a little,
## because she's been stuck on it since the Promenade.
func _render_jingle() -> PackedFloat32Array:
	var beat := int(JINGLE_TEMPO * JINGLE_RATE)
	var n := beat * JINGLE_TUNE.size()
	var out := PackedFloat32Array()
	out.resize(n)
	var notes: Array = []
	for i in JINGLE_TUNE.size():
		var m: int = JINGLE_TUNE[i]
		if m == 0:
			continue
		var held := 1
		while i + held < JINGLE_TUNE.size() and int(JINGLE_TUNE[i + held]) == 0:
			held += 1
		notes.append([i * beat, held * beat, m, 0.55])
	for b in JINGLE_BASS.size():
		notes.append([b * 4 * beat, 2 * beat, int(JINGLE_BASS[b]), 0.3])
		notes.append([(b * 4 + 2) * beat, 2 * beat, int(JINGLE_BASS[b]) + 7, 0.2])
	for note: Array in notes:
		var start: int = note[0]
		var length: int = int(note[1]) + int(0.2 * JINGLE_RATE)
		var f := 440.0 * pow(2.0, (float(note[2]) - 69.0) / 12.0)
		var amp: float = note[3]
		var ph := 0.0
		for j in mini(length, n - start):
			var t := j / JINGLE_RATE
			var wob := 1.0 + 0.007 * sin(TAU * 0.6 * (start + j) / JINGLE_RATE)
			ph += f * wob / JINGLE_RATE
			var env := minf(t / 0.006, 1.0) * exp(-t * 3.2)
			var tone := sin(TAU * ph) + 0.35 * sin(TAU * ph * 2.0) * exp(-t * 6.0) + 0.12 * sin(TAU * ph * 3.0) * exp(-t * 10.0)
			out[start + j] += tone * env * amp * 0.45
	return out
