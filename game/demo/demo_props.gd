extends RefCounted
## Things only the demo needs: Wally Pruitt's ice-cream van and Wally himself,
## Wren for when she climbs out of the bunk, and the sign at Frostwood's edge.
## The chassis carries a detailed concession model and an animated actor.

const MeshKit := preload("res://game/world/mesh_kit.gd")
const Actor := preload("res://game/characters/road_actor.gd")
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const Solids := preload("res://game/world/solids.gd")

const CREAM := Color("c4aa88")
const PINK := Color("e86a9a")
const MINT := Color("548077")
const IRON := Color("3b3433")
const GLASS := Color("26303f")
const CHROME := Color("c9c2b5")
const WOOD := Color("5b4131")
const INK := Color("1b1416")


## Pruitt's Polar Treats, parked on the shoulder at road position `z`, with
## Wally standing by the serving hatch. Returns the van (Wally is "Wally").
static func wally_van(z: float) -> Node3D:
	var root := Node3D.new()
	root.name = "WallyVan"
	root.add_child(preload("res://assets/models/concession.glb").instantiate())
	var st := MeshKit.begin()
	var glow := MeshKit.begin()
	# Body: a tall boxy van, pink with a cream band, a mint roof.
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 1.55, 0.4)), Vector3(2.2, 2.3, 4.4), PINK)
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 1.0, 0.4)), Vector3(2.24, 0.45, 4.44), CREAM)
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 2.76, 0.4)), Vector3(2.26, 0.14, 4.5), MINT)
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 1.15, -2.45)), Vector3(2.1, 1.4, 1.5), PINK)
	MeshKit.box(st, Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, 1.95, -2.05)), Vector3(1.9, 0.9, 0.05), GLASS)
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 0.55, -3.25)), Vector3(2.2, 0.25, 0.2), CHROME)
	for s in [-1.0, 1.0]:
		MeshKit.cylinder(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s * 0.75, 1.0, -3.2)), 0.16, 0.16, 0.06, 8, CHROME)
		MeshKit.cylinder(glow, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(s * 0.75, 1.0, -3.23)), 0.11, 0.11, 0.04, 8, Color("ffb347"))
	# Serving hatch on the right, awning propped open.
	MeshKit.box(st, Transform3D(Basis(), Vector3(1.11, 1.85, 0.6)), Vector3(0.04, 0.9, 2.2), GLASS)
	MeshKit.box(st, Transform3D(Basis(Vector3.BACK, -0.5), Vector3(1.45, 2.45, 0.6)), Vector3(0.9, 0.05, 2.4), PINK)
	MeshKit.box(st, Transform3D(Basis(), Vector3(1.12, 1.25, 0.6)), Vector3(0.06, 0.12, 2.3), CHROME)
	# The giant cone on the roof, a bit dented, and the loudspeaker.
	MeshKit.cylinder(st, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 4.20, 1.3)), 0.55, 0.09, 1.41, 8, Color("d9a35a"))
	MeshKit.box(st, Transform3D(Basis(), Vector3(0, 2.95, -0.6)), Vector3(0.3, 0.3, 0.3), IRON)
	MeshKit.cylinder(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 3.0, -0.75)), 0.12, 0.3, 0.35, 8, CHROME)
	# Hazard lights blinking on the corners.
	for s in [-1.0, 1.0]:
		MeshKit.box(glow, Transform3D(Basis(), Vector3(s * 1.05, 2.6, 2.6)), Vector3(0.16, 0.16, 0.08), Color("ff9a2a"))
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = MeshKit.finish(st)
	root.add_child(body)
	var lamps := MeshInstance3D.new()
	lamps.name = "Lamps"
	lamps.mesh = MeshKit.finish(glow, MeshKit.glow())
	root.add_child(lamps)
	var label := Label3D.new()
	label.text = "PRUITT'S\nPOLAR TREATS"
	label.font_size = 96
	label.render_priority = 12
	label.outline_render_priority = 11
	label.pixel_size = 0.00238
	label.double_sided = false
	label.shaded = false
	label.modulate = Color("411f19")
	label.outline_modulate = Color("ffdda2")
	label.outline_size = 18
	label.position = Vector3(0.0, 1.9, 2.609)
	root.add_child(label)

	# A painted panel on the cab, visible as you approach from behind Marge.
	var plate := MeshKit.begin()
	MeshKit.box(plate,Transform3D(Basis(),Vector3(0,1.38,-3.215)),Vector3(2.04,.73,.05),MINT)
	var sign := MeshInstance3D.new()
	sign.mesh = MeshKit.finish(plate)
	root.add_child(sign)
	var front := label.duplicate() as Label3D
	front.rotation.y = PI
	front.position = Vector3(0,1.38,-3.249)
	root.add_child(front)
	var notice := Label3D.new()
	notice.render_priority = 12
	notice.text = "SEEN ROSA?"
	notice.rotation = Vector3(-.054,PI*.5,0)
	notice.position = Vector3(1.182,1.714,.102)
	notice.font_size = 80
	notice.pixel_size = .00076
	notice.modulate = Color("481918")
	notice.outline_size = 0
	notice.double_sided = false
	root.add_child(notice)
	var wally := Actor.new("WALLY","stand")
	wally.name = "Wally"
	wally.rotation.y = -PI*.5
	wally.position = Vector3(2.0, 0.0, 0.9)
	root.add_child(wally)

	var p := Route.point(z) + Route.right(z) * 8.2
	p.y = Ground.height(p.x, p.z)
	var f := Route.forward(z)
	# Pulled over facing back up the road, hatch and Wally on the road side.
	root.transform = Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z) + PI - 0.12), p)
	var foot := root.transform * wally.position
	wally.position.y = Ground.height(foot.x,foot.z)-p.y
	for offset in [-2.0,0.0,1.55]:
		var c := root.transform * Vector3(0,0,offset)
		Solids.add(c.x,c.z,1.14)
	return root


static func wren() -> Node3D:
	var actor := Actor.new("WREN","sit")
	actor.position = Vector3(.982,2.035,3.59)
	actor.rotation.y = PI*.5
	actor.scale = Vector3.ONE*.907
	return actor


static func wren_at_radio(floor_v: float) -> Node3D:
	var actor := Actor.new("WREN","radio")
	actor.position = Vector3(-.8,floor_v+.51,-1.45)
	actor.scale = Vector3.ONE*.907
	actor.guarded = false
	return actor


## The hand-painted sign at the edge of the woods: the end of the demo.
static func frostwood_sign(z: float) -> Node3D:
	var root := Node3D.new()
	root.name = "FrostwoodSign"
	var st := MeshKit.begin()
	for x in [-2.6, 2.6]:
		MeshKit.box(st, Transform3D(Basis(), Vector3(x, 1.6, 0.0)), Vector3(0.3, 3.2, 0.3), WOOD)
	MeshKit.box(st, Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0, 3.1, 0.05)), Vector3(6.4, 1.9, 0.16), Color("d9c9a3"))
	MeshKit.box(st, Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0, 4.1, 0.05)), Vector3(6.6, 0.24, 0.3), Color("f2f6ff"))
	var board := MeshInstance3D.new()
	board.mesh = MeshKit.finish(st)
	root.add_child(board)
	var big := Label3D.new()
	big.text = "WELCOME TO FROSTWOOD"
	big.font_size = 120
	big.render_priority = 12
	big.outline_render_priority = 11
	big.pixel_size = 0.0036
	big.modulate = Color("1f3a6b")
	big.position = Vector3(0, 3.45, 0.15)
	big.rotation.z = 0.03
	root.add_child(big)
	var small := Label3D.new()
	small.text = "LIGHTS ON AFTER DARK"
	small.font_size = 110
	small.render_priority = 12
	small.outline_render_priority = 11
	small.pixel_size = 0.0034
	small.modulate = Color("b8322a")
	small.position = Vector3(0, 2.7, 0.15)
	small.rotation.z = 0.03
	root.add_child(small)
	var p := Route.point(z) + Route.right(z) * 7.5
	p.y = Ground.height(p.x, p.z) - 0.1
	# Facing oncoming traffic, angled a little toward the road.
	root.transform = Transform3D(Basis(Vector3.UP, atan2(-Route.forward(z).x, -Route.forward(z).z) - 0.35), p)
	for x in [-2.6, 2.6]:
		var post := root.transform * Vector3(x, 0.0, 0.0)
		Solids.add(post.x, post.z, 0.35)
	return root
