extends CanvasLayer
## Everything drawn over the game, styled like a comic: captions in cream boxes
## with ink borders, June's Echoes in radio green, a speedometer and hull gauge,
## the interaction prompt, objectives, fades and title cards.

signal speaking(who: String)
signal chosen(index: int)
signal lines_done
signal pause_toggled(paused: bool)

const TITLE_FONT := preload("res://assets/fonts/bowlby_one_sc/BowlbyOneSC-Regular.ttf")
const SLAB_FONT := preload("res://assets/fonts/alfa_slab_one/AlfaSlabOne-Regular.ttf")

const PAPER := Color("f6ecd2")
const INK := Color("1b1416")
const RADIO := Color("7dffb0")
const RADIO_BG := Color("16261e")
const SPEAKERS := {
	"DOT": Color("9d3619"), "WREN": Color("714119"), "WALLY": Color("982250"),
	"YOU": Color("2f6e8a"), "JUNE": Color("2f8f6a"), "RADIO": Color("2f8f6a"),
}

var _lines: Array[Dictionary] = []
var _line_left := 0.0
var _line_box: PanelContainer
var _line_speaker: Label
var _line_text: Label
var _prompt: Label
var objective_text := ""
var _objective: Label
var _hint: Label
var _hint_left := 0.0
var close_log: Label
var dispatch := PanelContainer.new()
var _hint_key := ""
var _gauges: Control
var _speed: Label
var _hull_bar: ProgressBar
var _condition: Label
var _skip: Label
var _lights: Label
var _crosshair: Control
var _reticle: Control
var _fade: ColorRect
var _card: VBoxContainer
var _card_title: Label
var _card_sub: Label
var _choices: VBoxContainer
var _choice_count := 0
const Cast := preload("res://assets/voices/cast.gd")
var speech := AudioStreamPlayer.new()
var voice_bus := -1
var waiting_for_voice := false


func mouth_open() -> float:
	if not speech.playing: return 0.0
	var db := AudioServer.get_bus_peak_volume_left_db(voice_bus,0)
	return smoothstep(-42,-11,db)

var scripted := false
var spoken_count := 0
var current_who := ""
var wally_known := false
var wren_known := false
var voice_misses := 0
var menu
var pad := false
var hit_left := 0.0
var reload_fraction := 0.0
var saved: Array[Dictionary] = []
var tapes: Array[String] = []
var archive: Array[String] = []
var stop_box: PanelContainer
var stop_label: Label
var _clock := 0.0


func _ready() -> void:
	layer = 10
	scripted = DisplayServer.get_name()=="headless"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bot="):
			scripted = true
	speech.process_mode = Node.PROCESS_MODE_PAUSABLE
	voice_bus = AudioServer.get_bus_index("RoadDialogue")
	if voice_bus < 0:
		voice_bus = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(voice_bus,"RoadDialogue")
	speech.bus = "RoadDialogue"
	add_child(speech)
	# The audio clock can run ahead of game time on slow frames.
	speech.finished.connect(func():
		if waiting_for_voice:
			waiting_for_voice = false
			_line_left = .24
	)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_crosshair = _dot(Vector2(6, 6), PAPER)
	root.add_child(_crosshair)
	_reticle = Control.new()
	_reticle.set_anchors_preset(Control.PRESET_CENTER)
	_reticle.draw.connect(_draw_reticle)
	_reticle.visible = false
	root.add_child(_reticle)

	_prompt = _label(32, Color("fff1a8"), true)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.position = Vector2(-400, 46)
	_prompt.size = Vector2(800, 40)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_prompt)

	_objective = _label(29, PAPER, true)
	_objective.position = Vector2(36, 28)
	_objective.add_theme_font_override("font", SLAB_FONT)
	root.add_child(_objective)

	_hint = _label(29, PAPER, true)
	_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hint.position = Vector2(-500, 80)
	_hint.size = Vector2(1000, 40)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_hint)
	dispatch.set_anchors_preset(Control.PRESET_CENTER)
	dispatch.position = Vector2(-414,-242)
	dispatch.custom_minimum_size = Vector2(828,272)
	dispatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = PAPER
	sheet.border_color = INK
	sheet.set_border_width_all(5)
	sheet.set_content_margin_all(30.)
	dispatch.add_theme_stylebox_override("panel",sheet)
	var entries := VBoxContainer.new()
	dispatch.add_child(entries)
	entries.add_theme_constant_override("separation",19)
	var shift_heading := _label(29,Color("853e2a"),false)
	shift_heading.text = "LANE 09      /      NIGHT SHIFT"
	entries.add_child(shift_heading)
	entries.add_child(HSeparator.new())
	for line in ["02:14    The tall ones stopped when we hit the lights.", "02:19    Keep the engine running. I’ll go get Len.", "02:26    Detain girl in yellow coat. Radio headset. Alive."]:
		var entry := _label(28,INK,false)
		entry.text = line
		entries.add_child(entry)
	close_log = _label(22,INK,false)
	close_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	entries.add_child(close_log)
	dispatch.hide()
	root.add_child(dispatch)

	stop_box = PanelContainer.new()
	stop_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	stop_box.position = Vector2(-405,46)
	stop_box.custom_minimum_size = Vector2(810,0)
	stop_label = _label(31, PAPER, false)
	stop_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stop_box.add_child(stop_label)
	root.add_child(stop_box)
	stop_box.hide()

	# Captions: a cream box with a thick ink border, the speaker's name on top.
	_line_box = PanelContainer.new()
	_line_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_line_box.position = Vector2(-520, -218)
	_line_box.custom_minimum_size = Vector2(1040, 0)
	_line_box.add_theme_stylebox_override("panel", _box(PAPER, INK))
	var v := VBoxContainer.new()
	_line_box.add_child(v)
	_line_speaker = _label(25, INK, false)
	_line_speaker.add_theme_font_override("font", TITLE_FONT)
	var heading := HBoxContainer.new()
	v.add_child(heading)
	_line_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(_line_speaker)
	_skip = _label(21,INK,false)
	heading.add_child(_skip)
	_line_text = _label(31, INK, false)
	_line_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_text.custom_minimum_size = Vector2(1000, 0)
	v.add_child(_line_text)
	_line_box.visible = false
	root.add_child(_line_box)

	_choices = VBoxContainer.new()
	_choices.set_anchors_preset(Control.PRESET_CENTER)
	_choices.position = Vector2(-380, 90)
	_choices.custom_minimum_size = Vector2(760, 0)
	_choices.add_theme_constant_override("separation", 8)
	root.add_child(_choices)

	# Gauges, bottom right: speed, hull and the headlight tell-tale.
	_gauges = PanelContainer.new()
	_gauges.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_gauges.position = Vector2(-308, -193)
	_gauges.custom_minimum_size = Vector2(260, 0)
	_gauges.add_theme_stylebox_override("panel", _box(PAPER, INK))
	var g := VBoxContainer.new()
	_gauges.add_child(g)
	_speed = _label(40, INK, false)
	_speed.add_theme_font_override("font", SLAB_FONT)
	g.add_child(_speed)
	_hull_bar = ProgressBar.new()
	_hull_bar.max_value = 100.0
	_hull_bar.show_percentage = false
	_hull_bar.custom_minimum_size = Vector2(230, 16)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("d9622b")
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("3a3330")
	_hull_bar.add_theme_stylebox_override("fill", fill)
	_hull_bar.add_theme_stylebox_override("background", bg)
	g.add_child(_hull_bar)
	_condition = _label(22, INK, false)
	g.add_child(_condition)
	_lights = _label(22, INK, false)
	g.add_child(_lights)
	root.add_child(_gauges)

	_card = VBoxContainer.new()
	_card.set_anchors_preset(Control.PRESET_CENTER)
	_card.position = Vector2(-700, -120)
	_card.custom_minimum_size = Vector2(1400, 0)
	_card_title = _label(96, PAPER, true)
	_card_title.add_theme_font_override("font", TITLE_FONT)
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(_card_title)
	_card_sub = _label(30, PAPER, true)
	_card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.add_child(_card_sub)
	_card.visible = false


	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(INK, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)
	root.add_child(_card)
	menu = preload("res://game/demo/logbook.gd").new()
	add_child(menu)
	menu.setup(self)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if dispatch.visible:
		close_log.text = "X   CLOSE" if pad else "E   CLOSE"
	hit_left = maxf(0, hit_left - delta)
	_clock += delta
	if _line_box.visible:
		_skip.text = "BACK   Skip" if pad else "ENTER   Skip"
		_line_left -= delta
		if _line_left <= 0.0 and not waiting_for_voice:
			_next_line()
	if _hint_left > 0.0:
		_hint_left -= delta
		_hint.modulate.a = clampf(_hint_left / 0.6, 0.0, 1.0)
	if _reticle.visible:
		_reticle.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var p := not get_tree().paused
		get_tree().paused = p
		menu.open_book(p)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p or asking() else Input.MOUSE_MODE_CAPTURED
		pause_toggled.emit(p)
		get_viewport().set_input_as_handled()
		return
	if get_tree().paused:
		return
	if _choice_count > 0:
		for i in _choice_count:
			if event.is_action_pressed("choice_%d" % (i + 1)):
				_pick(i)
				get_viewport().set_input_as_handled()
				return


## Queue a caption. `speaker` "JUNE" shows as an Echo on the radio.
# New exchanges are subtitled until the cast records them.
func caption(who: String, text: String) -> void:
	if who == "TRANSMISSION":
		archive.append("FM  /  " + text)
	# Respond to interactions before continuing a recorded tape.
	var slot := 0
	while slot < _lines.size() and _lines[slot].speaker != "JUNE": slot += 1
	_lines.insert(slot,{"speaker":who,"text":text,"time":1.6+text.length()*.055,"caption":true})
	if not talking(): _next_line()


func say(speaker: String, text: String, seconds := 0.0) -> void:
	if speaker == "JUNE" or speaker == "TRANSMISSION":
		archive.append(text if speaker == "JUNE" else "FM  /  " + text)
	if speaker == "JUNE":
		tapes.append(text)
	var t := seconds if seconds > 0.0 else 1.6 + text.length() * 0.055
	_lines.append({"speaker": speaker, "text": text, "time": t})
	if not _line_box.visible:
		_next_line()


# A moving Stilt takes priority over the next line, never the current take.
func warn(text: String) -> void:
	_lines.push_front({"speaker":"DOT","text":text,"time":1.6+text.length()*.055})
	if not talking(): _next_line()


func talking() -> bool:
	return _line_box.visible


func silence_voice() -> void:
	waiting_for_voice = false
	speech.stop()


## Skip to the next caption (the player pressed advance).
func skip_line() -> void:
	if _line_box.visible:
		silence_voice()
		_line_left = 0.0


# Keep the current sentence intact while replacing queued lines with a timely warning.
func drop_queued_tape() -> void:
	saved.clear()
	_lines = _lines.filter(func(line): return line.speaker != "JUNE")


func finish_sentence() -> void:
	saved.append_array(_lines.filter(func(line): return line.speaker == "JUNE"))
	_lines.clear()


func clear_lines() -> void:
	silence_voice()
	_lines.clear()
	_line_box.visible = false


func _next_line() -> void:
	silence_voice()
	current_who = ""
	if _lines.is_empty():
		_line_box.visible = false
		lines_done.emit()
		return
	var l: Dictionary = _lines.pop_front()
	var who: String = l["speaker"]
	current_who = who
	speaking.emit(who)
	var radio := who in ["JUNE", "TRANSMISSION"]
	_line_box.add_theme_stylebox_override("panel", _box(RADIO_BG, RADIO) if radio else _box(PAPER, INK))
	_line_speaker.text = {"JUNE":"ECHO   /   JUNE'S TAPE","DOT":"DOT   /   CAB","WALLY":("WALLY   /   ICE CREAM VAN" if wally_known else "VAN DRIVER"),"WREN":("WREN" if wren_known else "VOICE   /   BUNKS"),"TRANSMISSION":"UNKNOWN   /   LIVE RADIO"}.get(who, who)
	_line_speaker.add_theme_color_override("font_color", RADIO if radio else SPEAKERS.get(who, INK))
	_line_text.add_theme_color_override("font_color", Color("d8ffe8") if radio else INK)
	_skip.add_theme_color_override("font_color", RADIO if radio else INK)
	_line_text.text = l["text"]
	if who == "WALLY" and _line_text.text.begins_with("I'm Wally"): wally_known = true
	_line_left = l["time"]
	var take: String = Cast.TAKES.get(_line_text.text,"")
	if l.get("caption",false) and who != "TRANSMISSION" and take == "":
		pass
	elif take != "":
		var file := "res://assets/voices/" + take + ".wav"
		if ResourceLoader.exists(file):
			var track: AudioStream = load(file)
			_line_left = track.get_length()+.24
			if DisplayServer.get_name() != "headless" and menu.voices:
				speech.stream = track
				speech.volume_db = -2.5
				waiting_for_voice = not scripted
				speech.play()
				spoken_count += 1
			elif not menu.voices:
				_line_left = maxf(_line_left, l["time"])
		else:
			voice_misses += 1
	else:
		voice_misses += 1
	_line_box.visible = true


func prompt(text: String) -> void:
	_prompt.visible = not text.is_empty() and not stop_box.visible
	_prompt.text = text.replace("[E]", "[X]") if pad else text


func objective(text: String) -> void:
	objective_text = text
	_objective.text = ("▸ " + text) if text != "" else ""


func clear_hint(key: String) -> void:
	if _hint_key == key:
		hint("",0.0)


func hint(text: String, seconds := 5.0, key := "") -> void:
	_hint_key = key
	_hint.text = text.replace("[E]", "[X]").replace("[F]", "[Y]").replace("Click", "RT") if pad else text
	_hint_left = seconds
	_hint.modulate.a = 1.0


func show_gauges(on: bool) -> void:
	_gauges.visible = on


func set_gauges(speed_ms: float, hull: float, lights_on: bool, fault := false) -> void:
	var gear := "R   " if speed_ms < -.13 else ""
	_speed.text = "%s%d km/h" % [gear,roundi(absf(speed_ms)*3.6)]
	_hull_bar.value = hull
	_condition.text = "HULL   %d%%" % roundi(hull)
	_condition.modulate = Color("9a170c") if hull < 35 else Color.WHITE
	var key := "[Y]" if pad else "[F]"
	_lights.text = "RELAY FAULT" if fault and lights_on else ("LIGHTS ON" if lights_on else "Lights off   "+key)


## "dot" for walking, "reticle" for the harpoon gun, "" for none.
func set_aim(kind: String) -> void:
	_crosshair.visible = kind == "dot"
	_reticle.visible = kind == "reticle"


func black() -> void:
	_fade.color.a = 1.0


func fade(to_alpha: float, seconds: float) -> void:
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tw.tween_property(_fade, "color:a", to_alpha, seconds)


func card(title: String, sub: String) -> void:
	_card_title.text = title
	_card_sub.text = sub
	_card.visible = title != "" or sub != ""


func ask(options: Array[String]) -> void:
	for c in _choices.get_children():
		c.queue_free()
	_choice_count = options.size()
	for i in options.size():
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size",26)
		for state in ["normal","hover","pressed"]:
			var colour_key := "font_color" if state == "normal" else "font_%s_color" % state
			button.add_theme_color_override(colour_key,INK)
			button.add_theme_stylebox_override(state,_box(PAPER if state=="normal" else Color("ffb84d"),INK))
		button.text = "%s   %s" % [(["↑","→","↓"][i] if pad else str(i + 1)), options[i]]
		button.pressed.connect(_pick.bind(i))
		_choices.add_child(button)
	if not scripted:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func asking() -> bool:
	return _choice_count > 0


func _pick(i: int) -> void:
	if not asking() or get_tree().paused: return
	if not scripted: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_choice_count = 0
	for c in _choices.get_children():
		c.queue_free()
	chosen.emit(i)


func _draw_reticle() -> void:
	var c := Color("ffbe49") if hit_left > 0 else Color(PAPER, 0.95)
	if reload_fraction > 0:
		_reticle.draw_arc(Vector2.ZERO, 38, -PI/2, TAU * (1.0 - reload_fraction) - PI/2, 48, RADIO, 5)
	if hit_left > 0:
		for i in 4:
			var dir := Vector2.RIGHT.rotated(PI/4 + i * PI/2)
			_reticle.draw_line(dir * 14, dir * 35, c, 6)
	var r := 26.0 + sin(_clock * 6.0) * 1.5
	_reticle.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, INK, 6.0)
	_reticle.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, c, 3.0)
	for a in [0.0, PI * 0.5, PI, PI * 1.5]:
		var d := Vector2(cos(a), sin(a))
		_reticle.draw_line(d * (r - 10.0), d * (r + 12.0), INK, 6.0)
		_reticle.draw_line(d * (r - 10.0), d * (r + 12.0), c, 3.0)
	_reticle.draw_circle(Vector2.ZERO, 3.0, c)


func _label(size: int, col: Color, outlined: bool) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outlined:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _dot(size: Vector2, col: Color) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.draw.connect(func() -> void:
		c.draw_circle(Vector2.ZERO, size.x * 0.5 + 2.0, INK)
		c.draw_circle(Vector2.ZERO, size.x * 0.5, col))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(4)
	s.set_content_margin_all(16)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_offset = Vector2(6, 6)
	return s

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.3):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false


func interrupt() -> void:
	# Prioritise the next cue without truncating or replaying a recording.
	finish_sentence()


func resume_tape() -> void:
	_lines.append_array(saved)
	saved.clear()
	if not talking():
		_next_line()


func replay() -> void:
	if archive.is_empty() or asking():
		return
	for text in tapes:
		_lines.append({"speaker":"JUNE", "text":text, "time":2.4 + text.length()*0.06})
	if not talking():
		_next_line()



func stop_guide(show_it: bool, distance: float, speed: float, parked: bool) -> void:
	stop_box.visible = show_it
	_objective.visible = not show_it
	_hint.visible = not show_it
	if not show_it:
		return
	var brake := "LT" if pad else "S"
	var stand := "X" if pad else "E"
	var title := "ICE CREAM VAN     /     %d m" % maxi(0,roundi(distance))
	var action := "Optional stop    ·    [%s] Brake" % brake
	var colour := Color("154b4a")
	if parked:
		title = "PARKED    /    MEET THE DRIVER"
		action = "[%s] Stand up, then follow EXIT" % stand
	elif distance < -5 and speed < -.13:
		action = "Reversing   ·   %d m back to the van" % roundi(-distance)
	elif distance < -5:
		title = "VAN BEHIND YOU"
		action = "Stop and tap [%s] again to reverse" % brake
	elif distance < speed*speed/20.0 + absf(speed)*1.15 + 10 and speed > .5:
		colour = Color("962e1c")
		action = "Hold [%s] now to stop here" % brake
	elif absf(speed) < .5:
		action = "Roll closer to the pink van"
	stop_label.text = title + "\n" + action
	if stop_box.get_meta("colour",Color.BLACK) != colour:
		stop_box.set_meta("colour",colour)
		stop_box.add_theme_stylebox_override("panel",_box(colour,PAPER))


# A short reaction belongs to the current event. Do not append it to a long conversation.
func reaction(who: String, text: String, urgent := false) -> void:
	if asking(): return
	if talking():
		if not urgent or current_who in ["WALLY","WREN","TRANSMISSION"]:
			return
		interrupt()
	say(who,text)
	if urgent: resume_tape()
