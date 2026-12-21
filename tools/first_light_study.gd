extends SceneTree
var g
func _initialize(): call_deferred("run")
func shot(id:String):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://out/"+OS.get_cmdline_user_args()[-1]+id+".png")
func run():
	g = load("res://game/demo/demo.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.book._new_game()
	g.hud.fade(0.,.01)
	g.hud.hide()
	await shot("Home")
	var p = g.player
	p.yaw -= 1.38
	p.pitch = -.36
	await shot("Bed")
	g.home._use("quilt")
	g.home._use("keyring")
	g.hud._pick(0)
	g.home._enter()
	p.frozen = true
	p.conversation_frame = g.marge.body
	p.blend = 1.
	var tape_eye := Vector3(.119,2.678,-4.194)
	p.closeup = Transform3D(Basis.looking_at(Vector3(.105,2.31,-4.27)-tape_eye),tape_eye)
	await shot("Tape")
	g.director.ignition = ""
	g.director.beat = "route"
	p.frozen = false
	p.blend = 0.
	p.conversation_frame = null
	p.yaw = 0.
	p.pitch = deg_to_rad(-6.)
	g.marge.driver = "player"
	g.home.hide()
	await shot("Cab")
	var van = g.director._van
	var foot:Vector3 = van.get_node("Wally").position
	var eye := foot+Vector3(1.04,1.525,.33)
	p.frozen = true
	p.conversation_frame = van
	p.blend = 1.
	p.closeup = Transform3D(Basis.looking_at(foot+Vector3.UP*1.41-eye),eye)
	await shot("Wally")
	var shore = preload("res://game/demo/far_shore.gd").new()
	g.add_child(shore)
	shore.build(g)
	for row in shore.light_rows: row.show()
	shore.porch.show()
	p.conversation_frame = shore
	var close := Vector3(2.22,2.81,-13.6)
	p.closeup = Transform3D(Basis.looking_at(Vector3(6.9,1.98,-30.)-close),close)
	await shot("Window")
	quit()
