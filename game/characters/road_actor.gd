extends Node3D
## Joint-local meshes for the three people seen at conversation distance.
const Kit := preload("res://game/world/mesh_kit.gd")
const INK := Color("281f29")
const GOLD := Color("e6a840")
const LINEN := Color("cfb88c")
var head := Node3D.new()
var spine := Node3D.new()
var eyes := Node3D.new()
var brows: Array[Node3D] = []
var jaw := Node3D.new()
var arms: Array[Node3D] = []
var role: String
var pose: String
var clock := 0.0
var speech_weight := 0.0
var guarded := true
var blink_offset := 0.0
var passenger := false

# Elliptic cross sections, each defined by height, breadth, depth and fore/aft offset.
func loft(st: SurfaceTool, rings: Array, colour: Color, n := 12) -> void:
	for k in range(1,rings.size()):
		for j in n:
			var q := PackedVector3Array()
			for corner in [0,1,2,3]:
				var row: Array = rings[k-1 if corner < 2 else k]
				var a := TAU*(j+(.5 if corner in [0,3] else 1.5))/n
				q.append(Vector3(row[1]*sin(a),row[0],row[3]-row[2]*cos(a)))
			var mid := (j+1)*TAU/n
			Kit.quad(st,q[0],q[1],q[2],q[3],colour,Vector3(sin(mid),0,-cos(mid)))

func oval(st: SurfaceTool, p: Vector3, size: Vector3, c: Color) -> void:
	for i in 5:
		var a := PI*i/5
		var b := PI*(i+1)/5
		var xf := Transform3D(Basis.from_scale(Vector3(size.x,1,size.z)),p-Vector3.UP*size.y*cos(a))
		Kit.cylinder(st,xf,sin(a),maxf(0,sin(b)),size.y*(cos(a)-cos(b)),9,c)

func mount(parent: Node3D, st: SurfaceTool) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Kit.finish(st)
	parent.add_child(m)

func _init(who: String, stance: String) -> void:
	role = who
	blink_offset = 1.27 if who == "WALLY" else .53 if who == "WREN" else 0.0
	pose = stance
	var w := who == "WALLY"
	var kid := who == "WREN"
	var skin := Color("ce8860") if w else Color("c98259") if kid else Color("915335")
	var hair := Color("c9b8a0") if w else Color("432631") if kid else INK
	var coat := LINEN if w else GOLD if kid else Color("bd4726")
	var trim := Color("773729") if w else Color("187f80")
	var pants := Color("494059") if w else Color("293648")
	var seated := pose != "stand"
	var hip := Vector3.UP*(.09 if pose == "sit" or pose == "radio" else .50 if seated else .87)
	var st := Kit.begin()
	for side in [-1,1]:
		var h := hip+Vector3(.122*side,0,0)
		var k := h+Vector3(side*.022,.01,-.4) if seated else h+Vector3(.04*side,-.41,-.05)
		var foot := k+Vector3(.01*side,-.35,-.14 if seated else .05*side)
		Kit.limb(st,h,k,.122,.092,9,pants)
		Kit.limb(st,k,foot,.097,.068,9,pants)
		oval(st,k,Vector3(.094,.1,.094),pants)
		Kit.limb(st,foot,foot+Vector3.UP*.16,.083,.089,9,INK)
		oval(st,foot+Vector3(0,-.035,-.05),Vector3(.093,.079,.166),INK)
		Kit.limb(st,foot+Vector3.UP*.13,foot+Vector3.UP*.155,.091,.091,9,trim)
	mount(self,st)
	add_child(spine)
	spine.position = hip
	st = Kit.begin()
	loft(st,[[-.1,.18,.147,0],[.04,.243,.178,0],[.2,.275 if w else .21,.219 if w else .151,-.015],[.43,.252,.162,0],[.494,.213,.133,0],[.522,.09,.09,0]],coat)
	Kit.cylinder(st,Transform3D(Basis(),Vector3.UP*.48),.081,.071,.135,10,skin)
	oval(st,Vector3(0,.49,-.023),Vector3(.19,.069,.163),trim)
	if w:
		# Faded striped apron with a little enamel name badge.
		loft(st,[[-.172,.244,.204,0],[.045,.251,.187,0],[.2,.282,.222,-.018],[.32,.273,.194,-.01]],Color("924539"))
		oval(st,Vector3(.129,.395,-.144),Vector3(.068,.032,.014),trim)
	else:
		Kit.beam(st,Vector3(0,.06,-.181),Vector3(0,.451,-.161),.015,INK)
		Kit.beam(st,Vector3(.18,.475,-.127),Vector3(-.16,.02,-.165),.046,Color("63383a"))
		oval(st,Vector3(-.126,.095,-.171),Vector3(.092,.079,.04),INK)
		if kid:
			oval(st,Vector3(0,.465,.127),Vector3(.227,.122,.138),coat)
	mount(spine,st)
	spine.add_child(head)
	head.position = Vector3(0,.554,-.037)
	match who:
		"WALLY":
			head.add_child(preload("res://assets/models/wally_head.glb").instantiate())
			spine.add_child(preload("res://assets/models/wally_workwear.glb").instantiate())
		"WREN":
			head.add_child(preload("res://assets/models/wren_head.glb").instantiate())
			spine.add_child(preload("res://assets/models/wren_workwear.glb").instantiate())
		"DOT":
			head.add_child(preload("res://assets/models/dot_head.glb").instantiate())
			spine.add_child(preload("res://assets/models/dot_workwear.glb").instantiate())
	var eye_mesh := Kit.begin()
	for side in [-1,1]:
		oval(eye_mesh,Vector3(.055*side,0,-.13),Vector3(.024,.011,.009),Color("d2b99a"))
		oval(eye_mesh,Vector3(.053*side,0,-.137),Vector3(.01,.011,.005),INK)
		oval(eye_mesh,Vector3(.053*side-.003,.004,-.142),Vector3(.003,.003,.002),LINEN)
		var brow := Node3D.new()
		head.add_child(brow)
		brows.append(brow)
		brow.position = Vector3(.057*side,.158,-.126)
		var brow_mesh := Kit.begin()
		Kit.limb(brow_mesh,Vector3(-.03*side,0,-.015),Vector3(.033*side,0,.018),.011,.007,7,hair)
		mount(brow,brow_mesh)
	head.add_child(eyes)
	eyes.position.y = .12
	mount(eyes,eye_mesh)
	head.add_child(jaw)
	jaw.position = Vector3(0,.032,-.151)
	st = Kit.begin()
	oval(st,Vector3.ZERO,Vector3(.039,.005,.009),Color("642f30"))
	mount(jaw,st)
	for side in [-1,1]:
		var arm := Node3D.new()
		arms.append(arm)
		spine.add_child(arm)
		arm.position = Vector3(side*.22,.415,0)
		var elbow := Vector3(.072*side,-.278,-.042)
		var wrist := Vector3(.046*side,-.535,-.117)
		if seated:
			elbow = Vector3(.071*side,-.25,-.115)
			wrist = Vector3(-.051*side,-.24 if pose=="sit" else .009,-.35)
		oval_arm(arm,elbow,wrist,coat,trim,skin)

func oval_arm(arm: Node3D, elbow: Vector3, wrist: Vector3, coat: Color, trim: Color, skin: Color) -> void:
	var st := Kit.begin()
	oval(st,Vector3.ZERO,Vector3(.092,.093,.093),coat)
	Kit.limb(st,Vector3.ZERO,elbow,.094,.071,9,coat)
	oval(st,elbow,Vector3(.072,.072,.072),coat)
	Kit.limb(st,elbow,wrist,.074,.056,9,coat)
	Kit.limb(st,wrist.lerp(elbow,.18),wrist,.064,.06,9,trim)
	var axis := (wrist-elbow).normalized()
	var across := Vector3.RIGHT.cross(axis).normalized()
	var palm := wrist+axis*.04
	oval(st,palm,Vector3(.039,.05,.045),skin)
	for i in 4:
		var base := palm+across*(i-1.5)*.019+axis*.022
		var tip := base+axis*(.058-.009*absf(i-1.4))
		Kit.limb(st,base,tip,.013,.009,7,skin)
		Kit.limb(st,tip,tip-Vector3.RIGHT*signf(arm.position.x)*.019+axis*.017,.009,.007,7,skin)
	Kit.limb(st,palm-across*.026,palm-across*.055+axis*.035,.019,.012,8,skin)
	mount(arm,st)

func perform(dt: float, speaking: bool, target: Vector3, mouth: float) -> void:
	clock += dt
	var ease := 1.0-exp(-dt*6)
	speech_weight = lerpf(speech_weight,float(speaking),ease)
	var nervous := role == "WREN" and guarded
	var gaze := spine.to_local(target)-head.position
	var turn := clampf(atan2(-gaze.x,-gaze.z),-.88,.88)
	if role == "DOT" and not speaking: turn = -.16 if passenger else 0
	head.rotation.y = lerp_angle(head.rotation.y,turn*.82+sin(clock*1.7)*.042,ease)
	head.rotation.x = lerpf(head.rotation.x,clampf(atan2(gaze.y,gaze.length()),-.29,.26)-(.15 if nervous else .04)+speech_weight*.061*sin(clock*5),ease)
	spine.rotation.x = lerpf(spine.rotation.x,-.08-(.19 if nervous else 0.0)+.018*sin(clock*2.4),ease)
	spine.rotation.y = turn*.16 if pose!="drive" else 0.0
	for i in 2:
		var tension := -.26 if nervous else -.08 if role=="WALLY" else .035
		brows[i].rotation.z = (2*i-1)*(tension+sin(clock*2.8)*.082*speech_weight)
		brows[i].position.y = .157+speech_weight*.006*(1.0+sin(clock*4.1+i*.4))
	eyes.scale.y = clampf(absf(fmod(clock+blink_offset,3.71)-2.8)*18,.055,1)
	jaw.scale.y = lerpf(jaw.scale.y,1+speech_weight*mouth*2.6,1.-exp(-dt*24.))
	jaw.position.y = .032-.002*(jaw.scale.y-1.)
	head.rotation.z = lerp_angle(head.rotation.z, .025*sin(clock*1.3)+speech_weight*.045*sin(clock*2.2),ease)
	if pose=="drive":
		for arm in arms:
			arm.rotation.x = lerpf(arm.rotation.x,-.83 if passenger else 0.0,ease)
	if pose=="stand":
		arms[1].rotation.x = .09+speech_weight*(.58+.25*sin(clock*3))
		arms[0].rotation.x = .08+.045*sin(clock*2)
	if pose=="sit":
		arms[0].rotation.x = (.38 if nervous else .04)+speech_weight*.14*sin(clock*4)
		arms[1].rotation.x = .06+speech_weight*.17
