extends SceneTree
## Use a display and the Dummy audio driver. Measure the real stereo mix before device output.
## godot --audio-driver Dummy --resolution 640x360 --script tools/spatial_check.gd -- --start=300
var capture := AudioEffectCapture.new()
var bus := -1
var game
var failed := false

func _initialize() -> void:
	call_deferred("run")

func measure() -> Vector2:
	await create_timer(.32).timeout
	capture.clear_buffer()
	await create_timer(.45).timeout
	var total := Vector2.ZERO
	var count := capture.get_frames_available()
	for sample in capture.get_buffer(count):
		total += sample*sample
	return Vector2(sqrt(total.x/maxi(1,count)),sqrt(total.y/maxi(1,count)))

func check(ok: bool, note: String) -> void:
	print("PASS " if ok else "FAIL ",note)
	failed = failed or not ok

func run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("This test needs a display")
		quit(1)
		return
	game = load("res://game/demo/demo.tscn").instantiate()
	root.add_child(game)
	root.scaling_3d_scale = .35
	game.player.set_process(false)
	game.director.set_physics_process(false)
	game.pickers.set_physics_process(false)
	game.director.beat = "chase"
	game.pickers.spawn_wave(2,20.)
	await process_frame
	await process_frame
	bus = AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"DirectionTest")
	capture.buffer_length = 1.
	AudioServer.add_bus_effect(bus,capture)
	var b: Dictionary = game.pickers.buggies[0]
	var other: Dictionary = game.pickers.buggies[1]
	check(b.motor != other.motor and b.motor.get_parent()==b.node,"independent moving Picker sources")
	b.motor.bus = "DirectionTest"
	var camera: Camera3D = game.camera
	var center: Vector3 = game.marge.global_position+Vector3.UP*2.
	camera.global_transform = Transform3D(Basis.IDENTITY,center)
	b.node.global_position = center+Vector3(-5,0,-2)
	b.node.reset_physics_interpolation()
	await create_timer(.9).timeout
	var left := await measure()
	check(left.x>left.y*1.5 and left.x>.0001,"Picker on left "+str(left))
	camera.rotation.y = PI
	var right := await measure()
	check(right.y>right.x*1.5 and right.y>.0001,"listener turns around "+str(right))
	b.node.global_position = center+Vector3(-65,0,-26)
	b.node.reset_physics_interpolation()
	var far := await measure()
	check(far.length()<right.length()*.35,"distant engine quieter "+str(far))
	b.state="wreck"
	await process_frame
	await process_frame
	check(not b.motor.playing,"wreck silences engine")
	game.sound.cue("knock")
	var knock: AudioStreamPlayer3D = game.sound.transients.back()
	check(knock.get_parent()==game.marge.body,"knock follows bunk")
	game.night.footfall.emit(center+Vector3.RIGHT*9.)
	check(game.sound.transients.back().global_position.is_equal_approx(center+Vector3.RIGHT*9.),"footfall stays at contact")
	game.gun.pierced.emit(center+Vector3.LEFT*8.)
	check(game.sound.transients.back().global_position.is_equal_approx(center+Vector3.LEFT*8.),"pierce stays at contact")
	game.sound.stop_all()
	await process_frame
	await process_frame
	check(game.sound.transients.is_empty() and not other.motor.playing,"ending clears moving sources")
	AudioServer.remove_bus(bus)
	quit(int(failed))
