extends Node3D
## A service road that rejoins the highway before the van.
const Route := preload("res://game/world/route.gd")
const Kit := preload("res://game/world/mesh_kit.gd")
const Solids := preload("res://game/world/solids.gd")
const Ground := preload("res://game/demo/ground.gd")
var camp := preload("res://assets/models/relay_camp.glb").instantiate() as Node3D


func _letter(parent: Node3D, words: String, pos: Vector3, size: float) -> void:
	var l := Label3D.new()
	l.position = pos
	l.font_size = 80
	l.pixel_size = size/80.
	l.text = words
	l.render_priority = 12
	l.double_sided = false
	l.modulate = Color("ffe4a2")
	l.outline_size = 0
	parent.add_child(l)


func _ready() -> void:
	var st := Kit.begin()
	for z in range(530,680):
		var a := Vector3(Route.spur_x(z),.046,z)
		var b := Vector3(Route.spur_x(z+1),.046,z+1)
		var r := Vector3.RIGHT*Route.SPUR_HALF_WIDTH
		Kit.quad(st,a-r,b-r,b+r,a+r,Color("70594a"),Vector3.UP)
		for side in [-1.,1.]:
			var edge: Vector3 = r*side*.93+Vector3.UP*.007
			Kit.beam(st,a+edge,b+edge,.067,Color("ceb181"))
			for i in 2:
				var track := Vector3(1.14*side+.13*i,.005,0)
				Kit.beam(st,a+track,b+track,.035,Color("594539"))
	var fork := Vector3(Route.x_at(650.)+12.,0,650.)
	Kit.beam(st,fork-Vector3.UP*1.2,fork+Vector3.UP*3.22,.166,Color("553e33"))
	Solids.add(fork.x,fork.z,.17)
	Kit.box(st,Transform3D(Basis(),fork+Vector3.UP*2.64),Vector3(4.54,1.23,.14),Color("285653"))
	_letter(self,"RELAY   6    →\nPARTS   /   FM",fork+Vector3(0,2.64,.09),.427)
	var mesh := MeshInstance3D.new()
	mesh.mesh = Kit.finish(st)
	add_child(mesh)
	camp.position = Vector3(Route.spur_x(610.)+7.8,0,610.)
	camp.position.y = Ground.height(camp.position.x,camp.position.z)
	camp.rotation.y = -1.18
	add_child(camp)
	_letter(camp,"RELAY   6",Vector3(0,2.75,1.893),.434)
	for x in [-1.6,0.,1.6]:
		var p := camp.transform*Vector3(x,0,0)
		Solids.add(p.x,p.z,.91)
	for x in [-2.38,2.38]:
		for z in [-1.68,1.68]:
			var p := camp.transform*Vector3(x,0,z)
			Solids.add(p.x,p.z,.106)
