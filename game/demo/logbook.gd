extends CanvasLayer

const INK := Color("201a20")
const PAPER := Color("fff0c9")
const SLAB := preload("res://assets/fonts/alfa_slab_one/AlfaSlabOne-Regular.ttf")
const FILE := "user://driver.cfg"
var config := ConfigFile.new()
var hud
var column: VBoxContainer
var tape: Label
var page := 0
var resume: Button
var trim := 0
var quality := 1
var reduced := false
var sensitivity := 100
var volume := 75
var music := 65
var voices := true
var invert_y := false
var fov := 75
var fullscreen := false


func setup(owner_hud: Node) -> void:
	hud = owner_hud
	layer = 15
	visible = false
	config.load(FILE)
	var shade := ColorRect.new()
	shade.color = Color("170f18ee")
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.position = Vector2(-755,-460)
	row.add_theme_constant_override("separation", 80)
	shade.add_child(row)
	column = VBoxContainer.new()
	column.custom_minimum_size.x = 590
	column.add_theme_constant_override("separation", 7)
	row.add_child(column)
	resume = _button("Back to the road", func(): _close())
	for key in ["volume","music","voices","sensitivity","reduced","trim","invert_y","fov","fullscreen","quality"]:
		set(key,config.get_value("settings",key,get(key)))
		var b := _button("",Callable())
		b.pressed.connect(_cycle.bind(key,b))
		_refresh(key,b)
	_button("Previous radio page",_turn.bind(-1))
	_button("Next radio page",_turn.bind(1))
	_button("Restart run",_restart)
	_button("Quit to desktop",func(): get_tree().quit())
	tape = Label.new()
	tape.custom_minimum_size.x = 830
	tape.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tape.add_theme_color_override("font_color",PAPER)
	tape.add_theme_font_size_override("font_size",32)
	row.add_child(tape)


func _button(title: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.add_theme_font_override("font",SLAB)
	b.add_theme_font_size_override("font_size",28)
	b.custom_minimum_size.y = 49
	for state in ["normal","hover","pressed","focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = PAPER if state == "normal" else Color("ffb351")
		b.add_theme_stylebox_override(state,box)
	for key in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(key,INK)
	column.add_child(b)
	if action.is_valid():
		b.pressed.connect(action)
	return b


func _cycle(key: String,b: Button) -> void:
	match key:
		"quality": quality = (quality+1)%3
		"music": music = (music + 5) % 105
		"voices": voices = not voices
		"volume": volume = (volume + 5) % 105
		"sensitivity": sensitivity = 50 if sensitivity >= 200 else sensitivity + 25
		"reduced": reduced = not reduced
		"invert_y": invert_y = not invert_y
		"fov": fov = 60 if fov >= 100 else fov + 5
		"fullscreen": fullscreen = not fullscreen
		"trim": trim = (trim + 1) % 3
	config.set_value("settings",key,get(key))
	config.save(FILE)
	_refresh(key,b)


func _refresh(key: String,b: Button) -> void:
	var driver: Node = hud.get_parent().player
	match key:
		"quality":
			quality = clampi(quality,0,2)
			b.text = "Graphics   " + ["Performance","Balanced","High"][quality]
			var sun: DirectionalLight3D = hud.get_parent().sun
			sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL,DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][quality]
			sun.directional_shadow_max_distance = [64.,108.,220.][quality]
			if DisplayServer.get_name()!="headless":
				get_viewport().msaa_3d = Viewport.MSAA_4X if quality==2 else Viewport.MSAA_DISABLED
				get_viewport().scaling_3d_scale = [.67,.84,1.][quality]
		"music": b.text = "Music   %d%%" % music
		"voices":
			b.text = ("Temp voices   " if hud.speech.credit().is_empty() else "Voices: elevenlabs.io   ") + ("On" if voices else "Off")
			if not voices: hud.silence_voice()
		"volume":
			b.text = "Sound   %d%%" % volume
			AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.0001,volume/100.0)))
			AudioServer.set_bus_mute(0,volume == 0)
		"sensitivity":
			b.text = "Look speed   %d%%" % sensitivity
			driver.stick_speed = 2.6 * sensitivity / 100
			driver.mouse_sensitivity = 0.0022 * sensitivity / 100
		"reduced":
			b.text = "Shake and head bob   " + ("Off" if reduced else "On")
			driver.reduce_shake = reduced
			driver.head_bob = not reduced
		"invert_y":
			driver.invert_y = invert_y
			b.text = "Invert vertical look   " + ("On" if invert_y else "Off")
		"fov":
			driver.base_fov = fov
			b.text = "Field of view   %d" % fov
		"fullscreen":
			b.text = "Fullscreen   " + ("On" if fullscreen else "Off")
			if not hud.scripted:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		"trim": b.text = "Marge's trim   " + ["Paprika","Lagoon","Honey"][trim]


func open_book(on: bool) -> void:
	visible = on
	if on:
		page = maxi(0,ceili(hud.archive.size()/4.0)-1)
		_turn(0)
		resume.grab_focus()


func _turn(amount: int) -> void:
	var pages := maxi(1,ceili(hud.archive.size()/4.0))
	page = clampi(page+amount,0,pages-1)
	tape.text = "ROUTE NINE     /     PAUSED\n\n"
	tape.text += ("RT / LT   Drive / brake     X   Interact\nY   Lights     RT   Fire     Back   Skip line" if hud.pad else "WASD   Drive / walk     E   Interact\nF   Lights     Click   Fire     Enter   Skip line")
	tape.text += "\n\nRADIO LOG     %d / %d\n\n" % [page+1,pages]
	tape.text += "\n\n".join(hud.archive.slice(page*4,page*4+4))


func _close() -> void:
	get_tree().paused = false
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if hud.asking() else Input.MOUSE_MODE_CAPTURED
	hud.pause_toggled.emit(false)


func _restart() -> void:
	_close()
	get_tree().reload_current_scene()
