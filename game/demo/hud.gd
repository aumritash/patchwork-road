extends CanvasLayer
## Everything drawn over the game, styled like a comic: captions in cream boxes
## with ink borders, June's Echoes in radio green, a speedometer and hull gauge,
## the interaction prompt, objectives, fades and title cards.

signal chosen(index: int)
signal lines_done

const TITLE_FONT := preload("res://assets/fonts/bowlby_one_sc/BowlbyOneSC-Regular.ttf")
const SLAB_FONT := preload("res://assets/fonts/alfa_slab_one/AlfaSlabOne-Regular.ttf")

const PAPER := Color("f6ecd2")
const INK := Color("1b1416")
const RADIO := Color("7dffb0")
const RADIO_BG := Color("16261e")
const SPEAKERS := {
	"DOT": Color("d9622b"), "WREN": Color("c99a1c"), "WALLY": Color("d9467a"),
	"YOU": Color("2f6e8a"), "JUNE": Color("2f8f6a"), "RADIO": Color("2f8f6a"),
}

var _lines: Array[Dictionary] = []
var _line_left := 0.0
var _line_box: PanelContainer
var _line_speaker: Label
var _line_text: Label
var _prompt: Label
var _objective: Label
var _hint: Label
var _hint_left := 0.0
var _gauges: Control
var _speed: Label
var _hull_bar: ProgressBar
var _lights: Label
var _crosshair: Control
var _reticle: Control
var _fade: ColorRect
var _card: VBoxContainer
var _card_title: Label
var _card_sub: Label
var _choices: VBoxContainer
var _choice_count := 0
var _clock := 0.0
## Who is talking right now ("" when nobody is). The sound plays radio static
## under "JUNE".
var current_speaker := ""


func _ready() -> void:
	layer = 10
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

	_prompt = _label(26, PAPER, true)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.position = Vector2(-400, 46)
	_prompt.size = Vector2(800, 40)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_prompt)

	_objective = _label(24, PAPER, true)
	_objective.position = Vector2(36, 28)
	_objective.add_theme_font_override("font", SLAB_FONT)
	root.add_child(_objective)

	_hint = _label(22, PAPER, true)
	_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hint.position = Vector2(-500, 80)
	_hint.size = Vector2(1000, 40)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_hint)

	# Captions: a cream box with a thick ink border, the speaker's name on top.
	_line_box = PanelContainer.new()
	_line_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_line_box.position = Vector2(-520, -190)
	_line_box.custom_minimum_size = Vector2(1040, 0)
	_line_box.add_theme_stylebox_override("panel", _box(PAPER, INK))
	var v := VBoxContainer.new()
	_line_box.add_child(v)
	_line_speaker = _label(22, INK, false)
	_line_speaker.add_theme_font_override("font", TITLE_FONT)
	v.add_child(_line_speaker)
	_line_text = _label(27, INK, false)
	_line_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_text.custom_minimum_size = Vector2(1000, 0)
	v.add_child(_line_text)
	_line_box.visible = false
	root.add_child(_line_box)

	_choices = VBoxContainer.new()
	_choices.set_anchors_preset(Control.PRESET_CENTER)
	_choices.position = Vector2(-380, 170)
	_choices.custom_minimum_size = Vector2(760, 0)
	_choices.add_theme_constant_override("separation", 8)
	root.add_child(_choices)

	# Gauges, bottom right: speed, hull and the headlight tell-tale.
	_gauges = PanelContainer.new()
	_gauges.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_gauges.position = Vector2(-300, -150)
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
	_lights = _label(18, INK, false)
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
	root.add_child(_card)

	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(INK, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)
	# Title and end cards sit above the fade, so they read over black.
	root.move_child(_card, -1)


func _process(delta: float) -> void:
	_clock += delta
	if _line_box.visible:
		_line_left -= delta
		if _line_left <= 0.0:
			_next_line()
	if _hint_left > 0.0:
		_hint_left -= delta
		_hint.modulate.a = clampf(_hint_left / 0.6, 0.0, 1.0)
	if _reticle.visible:
		_reticle.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _choice_count > 0:
		for i in _choice_count:
			if event.is_action_pressed("choice_%d" % (i + 1)):
				_pick(i)
				get_viewport().set_input_as_handled()
				return


## Queue a caption. `speaker` "JUNE" shows as an Echo on the radio.
func say(speaker: String, text: String, seconds := 0.0) -> void:
	var t := seconds if seconds > 0.0 else 1.6 + text.length() * 0.055
	_lines.append({"speaker": speaker, "text": text, "time": t})
	if not _line_box.visible:
		_next_line()


func card_showing() -> bool:
	return _card.visible and _card_title.text + _card_sub.text != ""


func talking() -> bool:
	return _line_box.visible


## Skip to the next caption (the player pressed advance).
func skip_line() -> void:
	if _line_box.visible:
		_line_left = minf(_line_left, 0.0)


func clear_lines() -> void:
	_lines.clear()
	_line_box.visible = false


func _next_line() -> void:
	if _lines.is_empty():
		_line_box.visible = false
		current_speaker = ""
		lines_done.emit()
		return
	var l: Dictionary = _lines.pop_front()
	var who: String = l["speaker"]
	current_speaker = who
	var radio := who == "JUNE"
	_line_box.add_theme_stylebox_override("panel", _box(RADIO_BG, RADIO) if radio else _box(PAPER, INK))
	_line_speaker.text = "ECHO  ·  JUNE ON THE RADIO" if radio else who
	_line_speaker.add_theme_color_override("font_color", RADIO if radio else SPEAKERS.get(who, INK))
	_line_text.add_theme_color_override("font_color", Color("d8ffe8") if radio else INK)
	_line_text.text = l["text"]
	_line_left = l["time"]
	_line_box.visible = true


func prompt(text: String) -> void:
	_prompt.text = text


func objective(text: String) -> void:
	_objective.text = ("▸ " + text) if text != "" else ""


func hint(text: String, seconds := 5.0) -> void:
	_hint.text = text
	_hint_left = seconds
	_hint.modulate.a = 1.0


func show_gauges(on: bool) -> void:
	_gauges.visible = on


func set_gauges(speed_ms: float, hull: float, lights_on: bool) -> void:
	_speed.text = "%d km/h" % int(round(absf(speed_ms) * 3.6))
	_hull_bar.value = hull
	_lights.text = "LIGHTS ON" if lights_on else "lights off  [F]"


## "dot" for walking, "reticle" for the harpoon gun, "" for none.
func set_aim(kind: String) -> void:
	_crosshair.visible = kind == "dot"
	_reticle.visible = kind == "reticle"


func black() -> void:
	_fade.color.a = 1.0


func fade(to_alpha: float, seconds: float) -> void:
	var tw := create_tween()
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
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _box(PAPER, INK))
		var l := _label(26, INK, false)
		l.text = "%d   %s" % [i + 1, options[i]]
		p.add_child(l)
		_choices.add_child(p)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func asking() -> bool:
	return _choice_count > 0


func _pick(i: int) -> void:
	_choice_count = 0
	for c in _choices.get_children():
		c.queue_free()
	chosen.emit(i)


func _draw_reticle() -> void:
	var c := Color(PAPER, 0.95)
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
