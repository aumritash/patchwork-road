extends Node
## Keep the existing camera so weather, grading and lens effects stay attached.
var game
var active := false
var saved: Transform3D
var lens := 0.
var mouse := 0
var hide_ui := false
var writing := false
var result := ""

func setup(scene) -> void:
	game = scene
	process_mode = PROCESS_MODE_ALWAYS

func toggle() -> void:
	var cam: Camera3D = game.camera
	if active:
		cam.global_transform = saved
		cam.fov = lens
		game.hud.visible = not hide_ui
		Input.mouse_mode = mouse
		active = false
		get_tree().paused = false
		if result: game.hud.hint(result,4.)
	elif not get_tree().paused and not game.player.frozen and not game.hud.asking() and not game.hud.dispatch.visible:
		saved = cam.global_transform
		lens = cam.fov
		mouse = Input.mouse_mode
		hide_ui = not game.hud.visible
		game.hud.hide()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		result = ""
		active = true
		get_tree().paused = true

func capture() -> void:
	if writing: return
	writing = true
	await RenderingServer.frame_post_draw
	if active:
		var folder := ProjectSettings.globalize_path("user://photos")
		var path := folder+"/Road-%s-%d.png"%[Time.get_datetime_string_from_system().replace(":","-"),Time.get_ticks_msec()]
		var error := DirAccess.make_dir_recursive_absolute(folder)
		if error==OK: error = get_viewport().get_texture().get_image().save_png(path)
		result = "Saved to "+folder if error==OK else "Couldn’t save photo"
	writing = false

func _input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F8 and (active or not get_tree().paused):
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not active: return
	get_viewport().set_input_as_handled()
	var cam: Camera3D = game.camera
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"): toggle()
	elif event is InputEventMouseMotion:
		cam.rotation.y -= event.relative.x*.002
		cam.rotation.x = clampf(cam.rotation.x-event.relative.y*.002,-1.54,1.54)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT: capture()
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: cam.fov = maxf(20.,cam.fov-3.)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: cam.fov = minf(95.,cam.fov+3.)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F9: capture()

func axis(a:Key,b:Key) -> float:
	return float(Input.is_physical_key_pressed(a))-float(Input.is_physical_key_pressed(b))

func _process(dt:float) -> void:
	if not active: return
	var cam: Camera3D = game.camera
	var motion := cam.basis*Vector3(axis(KEY_D,KEY_A),0,axis(KEY_S,KEY_W))+Vector3.UP*axis(KEY_E,KEY_Q)
	var speed := 12. if Input.is_physical_key_pressed(KEY_SHIFT) else 3.
	cam.position = saved.origin+(cam.position-saved.origin+motion.normalized()*speed*dt).limit_length(32.)
