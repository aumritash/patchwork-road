extends AudioStreamPlayer3D
## Keep story dialogue intelligible on the roof and outside the cab.
## Use the real speaker for stereo direction, with capped distance loss.
var reference_only := false
var voice_bus := -1
var low: AudioEffectLowPassFilter
var high: AudioEffectHighPassFilter
var grit: AudioEffectDistortion


func setup() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	attenuation_model = ATTENUATION_DISABLED
	attenuation_filter_db = 0.
	panning_strength = .65
	voice_bus = AudioServer.get_bus_index("RoadDialogue")
	if voice_bus < 0:
		voice_bus = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(voice_bus,"RoadDialogue")
		AudioServer.add_bus_effect(voice_bus,AudioEffectHighPassFilter.new())
		AudioServer.add_bus_effect(voice_bus,AudioEffectDistortion.new())
		AudioServer.add_bus_effect(voice_bus,AudioEffectLowPassFilter.new())
	bus = "RoadDialogue"
	high = AudioServer.get_bus_effect(voice_bus,0)
	grit = AudioServer.get_bus_effect(voice_bus,1)
	low = AudioServer.get_bus_effect(voice_bus,2)
	grit.mode = AudioEffectDistortion.MODE_OVERDRIVE
	grit.drive = .18
	grit.post_gain = 2.
	high.resonance = .25
	low.resonance = .25


func locate(game, who: String) -> void:
	var director = game.director
	var at: Vector3 = game.marge.body.to_global(Vector3(-.84,3.16,-2.06))
	var ceiling := 18000.
	var floor_hz := 70.
	var raider := who in ["ROOK","BULL","SNARE","KITE"]
	panning_strength = .92 if who in ["DOT","WREN","WALLY","CALLER","WEATHER"] else .55
	match who:
		"DOT":
			at = game.crew.cook.head.global_position if game.crew.cook.visible else game.dot_node.global_position + Vector3.UP*1.22
		"WALLY":
			at = director._van.get_node("Wally").global_position + Vector3.UP*1.45
		"WREN":
			var by_radio: bool = director._wren_radio.visible
			var guest: Node3D = director._wren_radio if by_radio else director._wren
			at = guest.global_position + Vector3.UP*1.05
			if not by_radio: ceiling = lerpf(15000.,3250.,smoothstep(.15,.95,director.curtain.scale.z))
		"JUNE":
			at = game.marge.body.to_global(Vector3(0,2.24,-4.10))
			var live: bool = game.hud.active_line.get("live",false)
			ceiling = 2980. if live else 3550.
			floor_hz = 420. if live else 330.
		"WEATHER","CALLER":
			at = game.stop.to_global(game.stop.PHONE if who=="CALLER" else game.stop.RADIO)
			ceiling = 3400. if who=="CALLER" else 4700.
			floor_hz = 310.
		"TRANSMISSION":
			ceiling = 2450. if game.hud.active_line.get("text","")==director.facts.get("wally_reply","-") else 5500.
			floor_hz = 210.
		"ROOK","BULL","SNARE","KITE":
			ceiling = 4200.
			floor_hz = 300.
	global_position = at
	volume_db = -2.5*smoothstep(2.,14.,at.distance_to(game.camera.global_position))
	if who == "JUNE": volume_db += 1.8
	var radio := who=="JUNE"
	grit.drive = .105 if radio else .18
	grit.post_gain = .5 if radio else 2.
	if low.cutoff_hz != ceiling: low.cutoff_hz = ceiling
	if high.cutoff_hz != floor_hz: high.cutoff_hz = floor_hz
	if AudioServer.is_bus_effect_enabled(voice_bus,1) != (raider or radio):
		AudioServer.set_bus_effect_enabled(voice_bus,1,raider or radio)


# ElevenLabs' free plan requires this credit wherever its recordings play.
static func credit() -> String:
	return "Voices: elevenlabs.io" if OS.get_cmdline_user_args().has("--pitch-voices") else ""


# Local audition files stay out of the export and require an explicit preview launch.
func audition(take: String) -> AudioStream:
	var args := OS.get_cmdline_user_args()
	var pitch := args.has("--pitch-voices")
	if reference_only or (not pitch and not (take.begins_with("dot_") and args.has("--dot-audition"))):
		return null
	var folder := OS.get_executable_path().get_base_dir().path_join("Pitch voices" if pitch else "Dot audition")
	for ext in ["mp3","wav"]:
		var file := folder.path_join(take+"."+ext)
		if not FileAccess.file_exists(file): continue
		var clip: AudioStream = AudioStreamMP3.load_from_file(file) if ext=="mp3" else AudioStreamWAV.load_from_file(file)
		if clip and clip.get_length()>.1: return clip
	return null


const Movement := preload("res://assets/voices/mouth.gd")
var frames := PackedByteArray()


func select_take(take: String) -> void:
	var data: String = Movement.FRAMES.get(take,"")
	frames = data.hex_decode() if not data.is_empty() else PackedByteArray()


func mouth() -> Vector2:
	if not playing: return Vector2.ZERO
	if frames.is_empty():
		var peak := maxf(AudioServer.get_bus_peak_volume_left_db(voice_bus,0),
			AudioServer.get_bus_peak_volume_right_db(voice_bus,0))
		return Vector2(.7*smoothstep(-36,-11,peak),0)
	var t := maxf(0.,get_playback_position()+AudioServer.get_time_since_last_mix()-.02)*Movement.FPS
	var i := int(t)
	if i>=frames.size(): return Vector2.ZERO
	var a := frames[i]
	var b := frames[mini(i+1,frames.size()-1)]
	return Vector2(a>>4,a&15).lerp(Vector2(b>>4,b&15),t-i)/15.
