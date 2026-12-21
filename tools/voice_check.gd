extends SceneTree
## Run with a display, no physical audio device required.
## godot --audio-driver Dummy --resolution 704x396 --script tools/voice_check.gd -- --start=-1027
## The headless driver skips voice playback, so gameplay checks alone cannot verify the mix.

func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--start=-1027"):
		push_error("Use a display and pass -- --start=-1027 to start beside the crossing.")
		quit(1)
		return
	var game = preload("res://game/demo/demo.tscn").instantiate()
	root.add_child(game)
	game.director._flags["last_tape"] = true
	game.marge.set_lights(false)
	game.hud.menu.voices = true
	root.scaling_3d_scale = .45
	root.msaa_3d = Viewport.MSAA_DISABLED
	var recording := AudioEffectRecord.new()
	recording.format = AudioStreamWAV.FORMAT_16_BITS
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,recording)
	recording.set_recording_active(true)
	var start := Time.get_ticks_msec()
	var previous := ""
	var heard: Array[String] = []
	var confirmed := false
	var requested := false
	var completed := [false]
	game.hud.speech.finished.connect(func():
		if game.hud._line_text.text=="Lights! Turn the headlights on!": completed[0] = true)
	while Time.get_ticks_msec()-start < 35000:
		await process_frame
		if game.hud.talking() and previous!=game.hud._line_text.text:
			previous = game.hud._line_text.text
			var take: String = game.hud.Cast.TAKES.get(previous,"")
			heard.append(take)
			print(take,"  ",previous)
			if take=="dot_77": requested = true
			if take=="dot_78": confirmed = game.night.stilts[0].lit
		if requested and game.hud.speech.get_playback_position() >= 1.25:
			requested = false
			game.marge.set_lights(true)
		if game.director.stilt_stage=="done" and not game.hud.talking(): break
	recording.set_recording_active(false)
	var audio := recording.get_recording()
	AudioServer.remove_bus_effect(0,slot)
	game.sound.stop_all()
	game.hud.clear_lines()
	var ok: bool = completed[0] and confirmed and heard==["dot_76","dot_77","dot_78","dot_79"]
	ok = ok and game.hud.spoken_count==4 and game.hud.voice_misses==0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://out"))
	var saved := audio.save_to_wav("res://out/WhitePines-mix.wav" if OS.get_cmdline_user_args().has("--pines") else "res://out/Frostwood.wav")
	for i in 5: await process_frame
	print("Frostwood playback ", "passed" if ok and saved==OK else "failed")
	quit(int(not ok or saved!=OK))
