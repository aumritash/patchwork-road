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
	"DOT": Color("9d3619"), "WREN": Color("56348a"), "WALLY": Color("982250"),
	"YOU": Color("2f6e8a"), "JUNE": Color("2f8f6a"), "RADIO": Color("2f8f6a"),
}

var warning := Control.new()
var warning_text: Label
var bearing := Vector2.UP
var urgency := 0.

func track_ram(attacker: Dictionary, camera: Camera3D) -> void:
	warning.visible = not attacker.is_empty() and attacker.state=="ram"
	if not warning.visible: return
	clear_hint("raid")
	var dir: Vector3 = attacker.pos+Vector3.UP*1.6-camera.global_position
	var local := camera.global_basis.inverse()*dir
	bearing = Vector2(local.x,local.z).normalized()
	if local.z<0.:
		var aim := Vector2(local.x,-local.y)/-local.z
		if aim.length()<.18: bearing = Vector2.ZERO
		else: bearing = aim.normalized()
	urgency = attacker.get("urgency",0.)
	warning_text.text = "RAM   /   "+attacker.zone
	warning.queue_redraw()


func _draw_warning() -> void:
	# Camera-relative chevron. The caption always refers to the truck.
	if bearing.is_zero_approx(): return
	var tangent := bearing.orthogonal()
	var tip := bearing*(167.-urgency*24.)
	for width in [16.,8.]:
		var ink := INK if width>10. else Color("ffcc53").lerp(Color("ff714d"),urgency)
		for side in [-1.,1.]:
			warning.draw_line(tip,tip-bearing*16.+tangent*side*26.,ink,width,true)


var _lines: Array[Dictionary] = []
var _line_left := 0.0
var _line_box: PanelContainer
const FACES := preload("res://assets/cast_atlas.png")
const CAST_COLUMNS := {"DOT":0,"WREN":1,"WALLY":2,"JUNE":3}
var portrait := TextureRect.new()
var expression := 0
var _line_speaker: Label
var _source: Label
var _stilt_panel := PanelContainer.new()
var _stilt_title: Label
var _stilt_text: Label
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
var stores: Label
var _speed: Label
var _ratio: Label
var _kmh := 0.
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
var speech := preload("res://game/demo/voice.gd").new()
var waiting_for_voice := false
var active_line := {}
var pause_after := .24


func mouth_open() -> Vector2:
	return speech.mouth()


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
	add_child(speech)
	speech.setup()
	# The audio clock can run ahead of game time on slow frames.
	speech.finished.connect(func():
		if waiting_for_voice:
			waiting_for_voice = false
			_line_left = pause_after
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
	warning.set_anchors_preset(Control.PRESET_CENTER)
	warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning.draw.connect(_draw_warning)
	warning.hide()
	root.add_child(warning)
	warning_text = _label(24,Color("ffcc53"),true)
	warning_text.size = Vector2(350,38)
	warning_text.position = Vector2(-175,-226)
	warning_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.add_child(warning_text)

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
	_line_box.position = Vector2(-548, -45)
	_line_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_line_box.custom_minimum_size = Vector2(1096, 0)
	_line_box.add_theme_stylebox_override("panel", _box(PAPER, INK))
	var v := VBoxContainer.new()
	var row := HBoxContainer.new()
	_line_box.add_child(row)
	row.add_theme_constant_override("separation",18)
	portrait.custom_minimum_size = Vector2(148,148)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(portrait)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	_line_speaker = _label(34, INK, false)
	_line_speaker.add_theme_font_override("font", TITLE_FONT)
	var heading := HBoxContainer.new()
	v.add_child(heading)
	heading.add_theme_constant_override("separation",16)
	heading.add_child(_line_speaker)
	_source = _label(25,INK,false)
	_source.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_source.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_child(_source)
	_skip = _label(21,INK,false)
	heading.add_child(_skip)
	_line_text = _label(33, INK, false)
	_line_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_text.custom_minimum_size = Vector2(860, 0)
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
	_gauges = Control.new()
	_gauges.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_gauges.position = Vector2(-306,-256)
	_gauges.size = Vector2(278,230)
	_gauges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauges.draw.connect(_draw_cluster)
	root.add_child(_gauges)
	_speed = _instrument(49,17,45,148)
	_speed.add_theme_font_override("font",SLAB_FONT)
	_instrument(17,17,97,148).text = "KM/H"
	_instrument(17,173,22,82).text = "GEAR"
	_ratio = _instrument(38,173,42,82)
	_ratio.add_theme_font_override("font",SLAB_FONT)
	_ratio.modulate = Color("ffbc67")
	_condition = _instrument(19,10,126,111)
	_hull_bar = ProgressBar.new()
	_hull_bar.show_percentage = false
	_hull_bar.position = Vector2(126,134)
	_hull_bar.size = Vector2(128,13)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color.WHITE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("414748")
	_hull_bar.add_theme_stylebox_override("fill",fill)
	_hull_bar.add_theme_stylebox_override("background",bg)
	_gauges.add_child(_hull_bar)
	_lights = _instrument(19,0,156,278)
	stores = _instrument(17,0,193,278)

	_stilt_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_stilt_panel.position = Vector2(-475, 30)
	_stilt_panel.custom_minimum_size.x = 440
	var guide := VBoxContainer.new()
	_stilt_title = _label(27,PAPER,false)
	_stilt_title.add_theme_font_override("font",TITLE_FONT)
	_stilt_text = _label(26,PAPER,false)
	guide.add_child(_stilt_title)
	guide.add_child(_stilt_text)
	_stilt_panel.add_child(guide)
	_stilt_panel.hide()
	root.add_child(_stilt_panel)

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
	if speech.playing: speech.locate(get_parent(),current_who)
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
func _caller(take: String) -> String:
	return {"fm_patrol":"PATROL NINE", "fm_relay":"RELAY SIX"}.get(take,"UNKNOWN CALLER")


func _log_radio(who: String, text: String) -> void:
	var source := "JUNE" if who == "JUNE" else _caller(Cast.TAKES.get(text,""))
	archive.append(source + "  /  " + text)


func caption(who: String, text: String) -> void:
	if who == "TRANSMISSION":
		_log_radio(who,text)
	# Respond to interactions before continuing a recorded tape.
	var slot := 0
	while slot < _lines.size() and _lines[slot].speaker != "JUNE": slot += 1
	_lines.insert(slot,{"speaker":who,"text":text,"time":1.6+text.length()*.055,"caption":true})
	if not talking(): _next_line()


func show_drawing(plan: Control) -> void:
	var root := _line_box.get_parent()
	root.add_child(plan)
	root.move_child(plan,_line_box.get_index())


func live(text: String) -> void:
	# A live reply cannot be replayed at the cassette deck.
	_lines.append({"speaker":"JUNE","live":true,"text":text,"time":1.6+text.length()*.055})
	if not talking(): _next_line()


func say(speaker: String, text: String, seconds := 0.0) -> void:
	if speaker == "JUNE" or speaker == "TRANSMISSION":
		_log_radio(speaker,text)
	if speaker == "JUNE":
		tapes.append(text)
	var t := seconds if seconds > 0.0 else 1.6 + text.length() * 0.055
	_lines.append({"speaker": speaker, "text": text, "time": t})
	if not _line_box.visible:
		_next_line()


# A warning may cut a take. Replay an unfinished story sentence from its
# beginning, without logging it a second time or replaying expired chatter.
func warn(text: String, needs_dark := false) -> void:
	if asking() or (talking() and active_line.get("urgent",false)): return
	if talking() and _line_left > pause_after + .4 and not active_line.get("transient",false):
		if current_who in ["JUNE","WALLY","WREN","TRANSMISSION"] or active_line.get("caption",false):
			_lines.push_front(active_line)
	_lines.push_front({"speaker":"DOT","urgent":true,"needs_dark":needs_dark,"text":text,"time":1.6+text.length()*.055})
	_next_line()


func cancel_dark_warning() -> void:
	_lines = _lines.filter(func(l): return not l.get("needs_dark",false))
	if talking() and active_line.get("needs_dark",false):
		# Turning on the lights cancels pending warnings. Let spoken words finish.
		if speech.playing and waiting_for_voice: return
		silence_voice()
		_line_left = .12


func _gap(who: String, text: String, take: String) -> float:
	if take in ["dot_78","wally_29","june_53","wren_30","wren_81","dot_10"]: return .88
	if who=="TRANSMISSION" and take.begins_with("wally_"): return .98
	if who in ["KITE","SNARE","BULL"] or text.ends_with("!"): return .08
	if who == "JUNE": return .52
	if who == "WREN" and not wren_known: return .48
	if text.ends_with("?"): return .38
	return .20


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
	current_who = ""


func _next_line() -> void:
	silence_voice()
	current_who = ""
	if _lines.is_empty():
		_line_box.visible = false
		lines_done.emit()
		return
	var l: Dictionary = _lines.pop_front()
	active_line = l
	var who: String = l["speaker"]
	current_who = who
	speaking.emit(who)
	_line_text.text = l["text"]
	_line_left = l["time"]
	var take: String = Cast.TAKES.get(who+"|"+_line_text.text,Cast.TAKES.get(_line_text.text,""))
	_identify(who,_line_text.text,take)
	pause_after = _gap(who,_line_text.text,take)
	speech.locate(get_parent(),who)
	speech.pitch_scale = .87 if l.get("premonition",false) else 1.
	if l.get("caption",false) and who != "TRANSMISSION" and take == "":
		pass
	elif take != "":
		var file := "res://assets/voices/" + take + ".wav"
		if ResourceLoader.exists(file):
			var audition: AudioStream = speech.audition(take)
			var track: AudioStream = audition if audition else load(file)
			_line_left = track.get_length()/speech.pitch_scale+pause_after
			if DisplayServer.get_name() != "headless" and menu.voices:
				speech.select_take("" if audition else take)
				speech.stream = track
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


# A recording and a live caller can sound identical. Identify the source
# independently of the voice and keep strangers anonymous until introduced.
func _portrait(who: String, text: String, take: String) -> void:
	portrait.visible = who in CAST_COLUMNS and (who != "WREN" or wren_known)
	expression = 0
	if not portrait.visible: return
	if take in ["dot_60","dot_61","dot_62","dot_63"]:
		expression = 3
	elif "!" in text or take in ["dot_12","dot_76","dot_83","june_52"] or "patrol" in text.to_lower():
		expression = 1
	elif take in ["june_46","june_53","june_54","wally_23","wally_24","dot_01"] or "Rosa" in text or "sorry" in text.to_lower():
		expression = 2
	elif take in ["june_48","june_47","dot_60","dot_61","dot_62","dot_63"] or "Thank" in text or "Biscuit" in text or "coffee" in text:
		expression = 3
	var tile := AtlasTexture.new()
	tile.atlas = FACES
	var cell := FACES.get_size()/4.
	tile.region = Rect2(Vector2(CAST_COLUMNS[who],expression)*cell+Vector2.ONE*5.,cell-Vector2.ONE*10.)
	tile.filter_clip = true
	portrait.texture = tile


func _identify(who: String, text: String, take: String) -> void:
	if who == "WALLY" and text.begins_with("I'm Wally"):
		wally_known = true
	if who == "WREN" and ("I'm Wren" in text or text.begins_with("Wren. Just Wren.")):
		wren_known = true
	_portrait(who,text,take)
	var speaker := who
	var source := ""
	var accent: Color = SPEAKERS.get(who, INK)
	var paper := PAPER
	var ink := INK
	match who:
		"DOT":
			source = "CAR DECK" if text.begins_with("I’ll get the other door") else "IN THE CAB"
		"WALLY":
			speaker = "WALLY" if wally_known else "VAN DRIVER"
			source = "ICE CREAM VAN"
		"WREN":
			speaker = "WREN" if wren_known else "HIDDEN VOICE"
			source = "ON BOARD" if wren_known else "FROM THE BUNKS"
		"JUNE":
			source = "LIVE SIGNAL" if active_line.get("live",false) else "RECORDED TAPE"
			paper = RADIO_BG
			ink = Color("dcffeb")
			accent = RADIO
		"TRANSMISSION":
			source = "RADIO   /   REPEATED VOICE" if take.begins_with("wally_") else "LIVE RADIO"
			speaker = _caller(take)
			paper = Color("132133")
			ink = Color("e0f6ff")
			accent = Color("85d8ff")
		"WEATHER","CALLER":
			source = "STATION RADIO" if who=="WEATHER" else "PAYPHONE"
			speaker = "FORECAST" if who=="WEATHER" else "UNKNOWN"
			paper = Color("132133")
			ink = Color("e0f6ff")
			accent = Color("85d8ff")
		"ROOK","BULL","SNARE","KITE":
			source = "PICKER CAPTAIN" if who=="ROOK" else "PICKER RADIO"
			paper = Color("351a19")
			ink = Color("ffe0bb")
			accent = Color("ffab65")
	var remote := who in ["WEATHER","CALLER","ROOK","JUNE","TRANSMISSION","BULL","SNARE","KITE"]
	var box := _box(paper,accent)
	box.border_width_left = 12
	_line_box.add_theme_stylebox_override("panel",box)
	var badge := StyleBoxFlat.new()
	badge.bg_color = accent
	badge.content_margin_left = 15
	badge.content_margin_right = 15
	_line_speaker.add_theme_stylebox_override("normal",badge)
	_line_speaker.text = speaker
	_line_speaker.add_theme_color_override("font_color",INK if remote else Color.WHITE)
	_source.text = source
	_source.add_theme_color_override("font_color",accent)
	_line_text.add_theme_color_override("font_color",ink)
	_skip.add_theme_color_override("font_color",ink)


func show_stilts(active: bool, lights: bool, fault: bool, blackout: bool, frozen: int) -> void:
	_stilt_panel.visible = active and not asking() and not _card.visible and not dispatch.visible
	if not _stilt_panel.visible:
		return
	var key := "[Y]" if pad else "[F]"
	var title := "HEADLIGHTS OFF"
	var message := key + "  Turn on headlights\nto freeze nearby Stilts."
	var color := Color("ffb16b")
	if lights:
		title = "HEADLIGHTS ON"
		message = "Keep the lights on.\nStilts freeze in the light."
		color = Color("89ebda")
		if frozen > 0:
			title = "STILT FROZEN" if frozen == 1 else "%d STILTS FROZEN" % frozen
			message = "Keep the headlights on.\nThey move again in the dark."
		if fault:
			message = "Light freezes Stilts. Fix the\nfuse at the red box inside."
		if blackout:
			title = "LIGHTS CUT OUT"
			message = "Stilts can move again.\nFix the fuse at the red box."
			color = Color("ff986b")
	if _stilt_title.text != title:
		_stilt_title.text = title
		_stilt_title.add_theme_color_override("font_color",color)
		_stilt_panel.add_theme_stylebox_override("panel",_box(Color("111d2aef"),color))
	_stilt_text.text = message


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


func _instrument(size_px: int, x: float, y: float, width: float) -> Label:
	var l := _label(size_px,PAPER,false)
	l.position = Vector2(x,y)
	l.size = Vector2(width,0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gauges.add_child(l)
	return l


func _draw_cluster() -> void:
	var frame := _box(Color("192429"),Color("bd905b"))
	frame.set_corner_radius_all(20)
	frame.set_border_width_all(3)
	_gauges.draw_style_box(frame,Rect2(Vector2.ZERO,_gauges.size))
	var at := Vector2(91,85)
	for i in 41:
		var dir := Vector2.UP.rotated(lerpf(-2.07,2.07,i/40.))
		var colour := Color("586464")
		if i*2.5<=_kmh: colour = Color("ffb455") if i<34 else Color("fa6943")
		_gauges.draw_line(at+dir*(52 if i%4==0 else 58),at+dir*65,colour,4,true)
	_gauges.draw_line(Vector2(20,187),Vector2(258,187),Color("556264"),2)
	_gauges.draw_rect(Rect2(184,46,60,50),Color("0e1619"))


func show_gauges(on: bool) -> void:
	_gauges.visible = on


func set_gauges(speed_ms: float, hull: float, lights_on: bool, fault := false, blackout := false) -> void:
	var value := roundi(absf(speed_ms)*3.6)
	if value!=_kmh:
		_kmh = value
		_gauges.queue_redraw()
	_speed.text = str(value)
	var font_px := 38 if value>=100 else 49
	if _speed.get_theme_font_size("font_size")!=font_px:
		_speed.add_theme_font_size_override("font_size",font_px)
	_hull_bar.value = hull
	_ratio.text = get_parent().marge.drive_gear()
	_condition.text = "HULL %d%%" % roundi(hull)
	_condition.modulate = Color("ff8058") if hull<35. else Color.WHITE
	_hull_bar.modulate = Color("ff673e") if hull<35. else Color("8ad7bc")
	var key := "[Y]" if pad else "[F]"
	_lights.modulate = Color("8ad7bc") if lights_on else Color.WHITE
	_lights.text = ("HEADLIGHTS ON   " if lights_on else "HEADLIGHTS OFF   ")+key
	if lights_on and (fault or blackout):
		_lights.modulate = Color("ff8058")
		_lights.text = "POWER LOST" if blackout else "LIGHTS FLICKERING"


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
	# Park queued tape lines. A following safety warning can cut the active take.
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
	if urgent and who=="DOT":
		warn(text)
	elif not talking():
		say(who,text)
		active_line["transient"] = true
