extends CanvasLayer
## The pause menu: carry on, restart, quit, and the settings, styled like the
## HUD (cream paper, ink borders). Esc or Start opens and closes it; it pauses
## the game while it's open. Works with a mouse or a gamepad (the d-pad or
## stick moves between controls, A presses).
##
## Settings are saved to user://settings.cfg as soon as they change, and loaded
## at startup with `load_settings()`. The scene applies them when
## `settings_changed` fires.

signal toggled(open: bool)
signal settings_changed(settings: Dictionary)
signal restart_requested

const TITLE_FONT := preload("res://assets/fonts/bowlby_one_sc/BowlbyOneSC-Regular.ttf")
const SLAB_FONT := preload("res://assets/fonts/alfa_slab_one/AlfaSlabOne-Regular.ttf")
const PAPER := Color("f6ecd2")
const INK := Color("1b1416")
const ACCENT := Color("d9622b")
const PATH := "user://settings.cfg"

## Mouse sensitivity is shown as 1 to 10; this is radians per pixel at 1 and 10.
const MOUSE_MIN := 0.0006
const MOUSE_MAX := 0.0060

const DEFAULTS := {
	"mouse": 4.0, "fov": 75.0, "invert_y": false, "head_bob": true, "volume": 80.0, "fullscreen": false,
}

var settings: Dictionary = DEFAULTS.duplicate()
var is_open := false
## Leave the mouse alone when closing (the bot plays without capturing it).
var capture_mouse := true

var _first: Button
var _values: Dictionary = {}


static func mouse_to_radians(v: float) -> float:
	return lerpf(MOUSE_MIN, MOUSE_MAX, (v - 1.0) / 9.0)


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k: String in DEFAULTS:
			settings[k] = cfg.get_value("settings", k, DEFAULTS[k])
	_sync_controls()
	settings_changed.emit(settings)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k: String in settings:
		cfg.set_value("settings", k, settings[k])
	cfg.save(PATH)


func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_first.grab_focus()
	toggled.emit(true)


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	get_tree().paused = false
	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	toggled.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if is_open:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(INK, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(PAPER, INK, 6, 28))
	panel.theme = _theme()
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.custom_minimum_size = Vector2(760, 0)
	panel.add_child(col)

	var title := Label.new()
	title.text = "PAUSED"
	title.add_theme_font_override("font", TITLE_FONT)
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(buttons)
	_first = _button(buttons, "Carry on", close)
	_button(buttons, "Restart the demo", func() -> void: restart_requested.emit())
	_button(buttons, "Quit", func() -> void: get_tree().quit())

	var head := Label.new()
	head.text = "SETTINGS"
	head.add_theme_font_override("font", TITLE_FONT)
	head.add_theme_font_size_override("font_size", 34)
	head.add_theme_color_override("font_color", ACCENT)
	col.add_child(head)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 12)
	col.add_child(grid)
	_slider(grid, "mouse", "Mouse sensitivity", 1.0, 10.0, 0.5)
	_slider(grid, "fov", "Field of view", 60.0, 100.0, 1.0)
	_toggle(grid, "invert_y", "Invert look up and down")
	_toggle(grid, "head_bob", "Head bob")
	_slider(grid, "volume", "Volume", 0.0, 100.0, 5.0)
	_toggle(grid, "fullscreen", "Full screen")

	var foot := Label.new()
	foot.text = "Settings save as you change them.   Esc or Start to carry on."
	foot.add_theme_font_size_override("font_size", 22)
	foot.add_theme_color_override("font_color", Color(INK, 0.7))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(foot)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 64)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _slider(grid: GridContainer, key: String, text: String, lo: float, hi: float, step: float) -> void:
	grid.add_child(_row_label(text))
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(300, 36)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_ALL
	grid.add_child(s)
	var v := Label.new()
	v.custom_minimum_size = Vector2(70, 0)
	grid.add_child(v)
	_values[key] = [s, v]
	s.value_changed.connect(func(x: float) -> void:
		v.text = str(int(x)) if step >= 1.0 else str(x)
		_store(key, x))


func _toggle(grid: GridContainer, key: String, text: String) -> void:
	grid.add_child(_row_label(text))
	var c := CheckButton.new()
	c.focus_mode = Control.FOCUS_ALL
	grid.add_child(c)
	var v := Label.new()
	grid.add_child(v)
	_values[key] = [c, v]
	c.toggled.connect(func(on: bool) -> void:
		v.text = "On" if on else "Off"
		_store(key, on))


func _row_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	return l


func _store(key: String, value: Variant) -> void:
	if settings.get(key) == value:
		return
	settings[key] = value
	save_settings()
	settings_changed.emit(settings)


## Put the saved values into the controls without firing their signals.
func _sync_controls() -> void:
	for key: String in _values:
		var ctl: Control = _values[key][0]
		var lab: Label = _values[key][1]
		if ctl is HSlider:
			var x: float = settings[key]
			(ctl as HSlider).set_value_no_signal(x)
			lab.text = str(int(x)) if (ctl as HSlider).step >= 1.0 else str(x)
		else:
			var on: bool = settings[key]
			(ctl as CheckButton).set_pressed_no_signal(on)
			lab.text = "On" if on else "Off"


func _theme() -> Theme:
	var t := Theme.new()
	t.default_font = SLAB_FONT
	t.default_font_size = 26
	t.set_color("font_color", "Label", INK)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, "CheckButton", INK)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", PAPER)
	t.set_color("font_focus_color", "Button", PAPER)
	t.set_color("font_pressed_color", "Button", PAPER)
	t.set_stylebox("normal", "Button", _box(Color("fff7e4"), INK, 4, 10))
	t.set_stylebox("hover", "Button", _box(ACCENT, INK, 4, 10))
	t.set_stylebox("focus", "Button", _box(ACCENT, INK, 4, 10))
	t.set_stylebox("pressed", "Button", _box(INK, INK, 4, 10))
	var ring := _box(Color(0, 0, 0, 0), ACCENT, 4, 4)
	for state in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		t.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("focus", "CheckButton", ring)
	t.set_stylebox("focus", "HSlider", ring)
	var track := _box(Color("e0d2b0"), INK, 3, 0)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", track)
	var fill := _box(ACCENT, INK, 3, 0)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	return t


func _box(bg: Color, border: Color, width: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_content_margin_all(pad)
	s.content_margin_left = pad + 8
	s.content_margin_right = pad + 8
	return s
