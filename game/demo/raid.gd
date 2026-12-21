extends Node3D
## One line can be attached at a time. Both the cable and its source can be shot.
signal launched(at: Vector3)
signal hooked(offset: Vector3)
const Kit := preload("res://game/world/mesh_kit.gd")
var source: Dictionary = {}
var line := MeshInstance3D.new()
var grips: Array[Node3D] = []
var rider := MeshInstance3D.new()
var elapsed := 0.
var anchor := Vector3.ZERO
var tip := Vector3.ZERO
var side := 1.
var socket := Vector3.ZERO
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
	launched.emit(b.pos + Vector3.UP*2.15)
	boarding = b.kind == 2
	side = 1. if (b.pos-truck.position).dot(truck.right())>0 else -1.
	# Attach alongside a flanker and at the stern for a pursuer.
	var aft: float = (truck.position-b.pos).dot(truck.forward())
	socket = Vector3(1.25*side,4.74 if boarding else 2.35,clampf(aft/1.1,1.,6.77))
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
	var end: Vector3 = truck.body.to_global(socket)
	if elapsed >= .42 and elapsed-dt < .42: hooked.emit(socket)
	tip = anchor.lerp(end,minf(1.,elapsed/.42))
	line.position = anchor
	if anchor.distance_to(tip)>.01:
		line.look_at(tip)
		line.scale.z = anchor.distance_to(tip)
	var progress := clampf((elapsed-.42)/(2.53 if boarding else 3.25),0.,1.)
	if boarding and progress>0.:
		rider.show()
		rider.position = anchor.lerp(tip,progress)+Vector3.UP*(.34+.13*sin(progress*31.))
		# Cross the line first, then vault the rail and strike the deck.
		if progress>=1.:
			var vault := clampf((elapsed-2.95)/.72,0.,1.)
			rider.position = tip+truck.right()*side*(.35-vault*.84)+Vector3.UP*(.34+.57*sin(vault*PI))
			rider.rotation.x = -.9*smoothstep(.45,1.,vault)
		else:
			rider.rotation.x = 0.
		rider.rotation.y = truck.yaw
		for i in 2: grips[i].rotation.x = .44*sin(progress*31.+i*PI)
		rider.rotation.z = .14*sin(progress*24.)
	elif elapsed>.42:
		truck.cable_drag = 2.4
	if boarding and elapsed>3.67:
		var rush := smoothstep(3.67,5.52,elapsed)
		rider.rotation.x = lerpf(-.9,-.19,smoothstep(3.67,4.08,elapsed))
		rider.position = truck.body.to_global(Vector3(lerpf(side*.76,-.75,rush),5.08+.07*absf(sin(elapsed*11.)),lerpf(socket.z,.7,rush)))
		for i in 2: grips[i].rotation.x = .7*sin(elapsed*11.+i*PI)
	if boarding and elapsed>5.52:
		var drop := smoothstep(5.52,6.19,elapsed)
		rider.position = truck.body.to_global(Vector3(lerpf(-.75,-.25,drop),lerpf(5.08,2.16,drop),.7+smoothstep(6.19,7.62,elapsed)*1.48))
		rider.rotation.x = -.19-.67*sin(drop*PI)
		rider.rotation.y = truck.yaw+PI*drop
	if elapsed<(7.62 if boarding else 3.67): return false
	release_line(truck)
	return boarding
