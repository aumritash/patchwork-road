extends Node3D
## One line can be attached at a time. Both the cable and its source can be shot.
const Kit := preload("res://game/world/mesh_kit.gd")
var source: Dictionary = {}
var line := MeshInstance3D.new()
var grips: Array[Node3D] = []
var rider := MeshInstance3D.new()
var elapsed := 0.
var anchor := Vector3.ZERO
var tip := Vector3.ZERO
var side := 1.
var boarding := false


func _ready() -> void:
	var st := Kit.begin()
	Kit.limb(st,Vector3.ZERO,Vector3.FORWARD,.047,.047,7,Color("f6ac38"))
	line.mesh = Kit.finish(st)
	add_child(line)
	st = Kit.begin()
	var leather := Color("422c28")
	var paint := Color("a63b26")
	Kit.limb(st,Vector3(0,-.27,0),Vector3(0,.31,-.06),.18,.26,9,leather)
	Kit.limb(st,Vector3(0,.29,-.08),Vector3(0,.55,-.12),.163,.145,9,paint)
	Kit.limb(st,Vector3(0,.41,-.103),Vector3(0,.474,-.11),.172,.167,9,Color("1f2224"))
	for s in [-1,1]:
		var pivot := Node3D.new()
		rider.add_child(pivot)
		grips.append(pivot)
		pivot.position = Vector3(.18*s,.23,-.03)
		var sleeve := Kit.begin()
		var elbow := Vector3(s*.34,.06,-.17)
		var hand := Vector3(.0,.0,-.39+s*.1)
		Kit.limb(sleeve,Vector3(s*.18,.23,-.03),elbow,.095,.074,8,paint)
		Kit.limb(sleeve,elbow,hand,.076,.06,8,leather)
		var arm := MeshInstance3D.new()
		arm.mesh = Kit.finish(sleeve)
		pivot.add_child(arm)
		arm.position = -pivot.position
		var knee := Vector3(s*.173,-.53,-.14)
		Kit.limb(st,Vector3(.09*s,-.21,0),knee,.11,.086,8,leather)
		Kit.limb(st,knee,Vector3(s*.152,-.69,.26),.088,.066,8,Color("242027"))
	# Kite wears a slotted flight mask and a salvaged copper breathing hose.
	for s in [-1,1]:
		Kit.limb(st,Vector3(.072*s,.425,-.239),Vector3(.072*s,.425,-.273),.051,.045,10,Color("e7a930"))
		Kit.limb(st,Vector3(.072*s,.425,-.273),Vector3(.072*s,.425,-.28),.034,.032,10,Color("234846"))
		Kit.limb(st,Vector3(s*.22,.28,0),Vector3(s*.28,.19,-.11),.126,.108,7,Color("e49438"))
		Kit.limb(st,Vector3(.065*s,.36,-.229),Vector3(.125*s,.22,-.265),.019,.021,8,Color("bb7542"))
	Kit.limb(st,Vector3(0,.35,-.24),Vector3(0,.35,-.293),.076,.06,8,Color("343637"))
	rider.mesh = Kit.finish(st)
	add_child(rider)
	hide()


func launch(b: Dictionary, truck: Node3D) -> void:
	source = b
	boarding = b.kind == 2
	side = 1. if (b.pos-truck.position).dot(truck.right())>0 else -1.
	elapsed = 0.
	rider.hide()
	show()


func release_line(truck: Node3D) -> void:
	truck.cable_drag = 0.
	source = {}
	hide()


func hit(p: Vector3) -> bool:
	if source.is_empty(): return false
	if rider.visible and rider.position.distance_to(p)<.91: return true
	return Geometry3D.get_closest_point_to_segment(p,anchor,tip).distance_to(p)<.37


func advance(dt: float, truck: Node3D) -> bool:
	if source.is_empty(): return false
	elapsed += dt
	if source.state!="chase" or source.pos.distance_to(truck.position)>43.:
		release_line(truck)
		return false
	anchor = source.pos + Vector3.UP*2.15
	var end: Vector3 = truck.body.to_global(Vector3(1.25*side,4.74 if boarding else 2.35,6.77))
	tip = anchor.lerp(end,minf(1.,elapsed/.42))
	line.position = anchor
	if anchor.distance_to(tip)>.01:
		line.look_at(tip)
		line.scale.z = anchor.distance_to(tip)
	var progress := clampf((elapsed-.42)/3.25,0.,1.)
	if boarding and progress>0.:
		rider.show()
		rider.position = anchor.lerp(tip,progress)+Vector3.UP*(.34+.13*sin(progress*31.))
		rider.rotation.y = truck.yaw
		for i in 2: grips[i].rotation.x = .44*sin(progress*31.+i*PI)
		rider.rotation.z = .14*sin(progress*24.)
	elif elapsed>.42:
		truck.cable_drag = 2.4
	if progress<1.: return false
	release_line(truck)
	return boarding
