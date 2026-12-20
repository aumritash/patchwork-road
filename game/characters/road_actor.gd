extends Node3D
## Joint-local meshes for the three people seen at conversation distance.
const Kit := preload("res://game/world/mesh_kit.gd")
const INK := Color("281f29")
const GOLD := Color("e6a840")
const LINEN := Color("cfb88c")
const RIGS := {
	"DOT": preload("res://assets/models/dot_rig.glb"),
	"WREN": preload("res://assets/models/wren_rig.glb"),
	"WALLY": preload("res://assets/models/wally_rig.glb"),
}
var skeleton: Skeleton3D
var neck: int
var cup: Node3D
var busy := false
var alarm := false
var head := Node3D.new()
var spine := Node3D.new()
var eyes := Node3D.new()
var brows: Array[Node3D] = []
const Mouth := preload("res://game/characters/mouth.gd")
var face_paint: ShaderMaterial
var jaw: Mouth
var elbows: Array[Node3D] = []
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

var pupils := Node3D.new()
var wrists: Array[Node3D] = []
var glance := 0.
var look_out := false
var receiving := false
var listen_weight := 0.
var legs := Skeleton3D.new()


func segment(id: String, parent: int, offset: Vector3, geometry: SurfaceTool, origin: Vector3) -> int:
	var bone := legs.add_bone(id)
	if parent>=0: legs.set_bone_parent(bone,parent)
	legs.set_bone_rest(bone,Transform3D(Basis(),offset))
	legs.reset_bone_pose(bone)
	var joint := BoneAttachment3D.new()
	legs.add_child(joint)
	joint.bone_name = id
	var pivot := Node3D.new()
	joint.add_child(pivot)
	pivot.position = -origin
	mount(pivot,geometry)
	return bone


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
	add_child(legs)
	var hip := Vector3.UP*(.09 if pose == "sit" or pose == "radio" else .50 if seated else .87)
	var st := Kit.begin()
	for side in [-1,1]:
		st = Kit.begin()
		var h := hip+Vector3(.122*side,0,0)
		var k := h+Vector3(side*.022,.01,-.4) if seated else h+Vector3(.04*side,-.41,-.05)
		var foot := k+Vector3(.01*side,-.35,-.14 if seated else .05*side)
		fabric(st,h,k,[[0,.122,0,.1],[.25,.127,.02,0],[.68,.103,.03,0],[.79,.109,.035,.03],[.85,.096,.04,.22],[1,.096,0,.06]],pants,side)
		var thigh := segment("Hip%d"%side,-1,h,st,h)
		st = Kit.begin()
		fabric(st,k,foot,[[0,.096,0,0],[.14,.1,.03,.08],[.2,.09,.03,.2],[.39,.093,.02,0],[.58,.077,.02,.1],[.67,.089,.02,0],[.78,.067,0,.18],[1,.058,0,.1]],pants,side)
		oval(st,k,Vector3(.096,.102,.097),pants)
		oval(st,k+Vector3(0,.003,-.072),Vector3(.075,.087,.037),pants.lightened(.12))
		var shin := segment("Knee%d"%side,thigh,k-h,st,k)
		st = Kit.begin()
		Kit.limb(st,foot,foot+Vector3.UP*.16,.083,.089,9,INK)
		oval(st,foot+Vector3(0,-.035,-.05),Vector3(.093,.079,.166),INK)
		Kit.limb(st,foot+Vector3.UP*.13,foot+Vector3.UP*.155,.091,.091,9,trim)
		segment("Boot%d"%side,shin,foot-k,st,foot)
	add_child(spine)
	spine.position = hip
	st = Kit.begin()
	loft(st,[[-.1,.18,.147,0],[.04,.243,.178,0],[.2,.275 if w else .21,.219 if w else .151,-.015],[.43,.252,.162,0],[.494,.213,.133,0],[.522,.09,.09,0]],coat)
	var neck_base := Transform3D(Basis(),Vector3.UP*.48)
	if who=="DOT":
		Kit.cylinder(st,neck_base,.074,.069,.169,10,Color("6f3827"))
	else:
		Kit.cylinder(st,neck_base,.081,.071,.135,10,skin)
		oval(st,Vector3(0,.49,-.023),Vector3(.19,.069,.163),trim)
	if w:
		# Faded striped apron with a little enamel name badge.
		loft(st,[[-.172,.244,.204,0],[.045,.251,.187,0],[.2,.282,.222,-.018],[.32,.273,.194,-.01]],Color("924539"))
		loft(st,[[.282,.273,.198,-.022],[.302,.281,.212,-.014],[.316,.277,.203,-.015]],trim.darkened(.22))
		for s in [-1,1]:
			Kit.limb(st,Vector3(.018*s,.325,-.205),Vector3(.156*s,.365,-.15),.005,.013,6,coat.darkened(.18))
		oval(st,Vector3(.104,.394,-.163),Vector3(.062,.03,.014),trim)
		oval(st,Vector3(.104,.394,-.17),Vector3(.05,.019,.01),LINEN)
	else:
		Kit.beam(st,Vector3(0,.06,-.181),Vector3(0,.451,-.161),.015,INK)
		Kit.beam(st,Vector3(.18,.475,-.127),Vector3(-.16,.02,-.165),.046,Color("63383a"))
		oval(st,Vector3(-.126,.095,-.171),Vector3(.092,.079,.04),INK)
		for s in [-1,1]:
			for i in 3:
				var hem := Vector3(.035*s,.22+i*.047,-.167)
				Kit.limb(st,hem,hem+Vector3(.145*s,.038,.044),.004,.014,6,coat.darkened(.16))
		if kid:
			oval(st,Vector3(0,.465,.127),Vector3(.227,.122,.138),coat)
	mount(spine,st)
	spine.add_child(head)
	head.position = Vector3(0,.554,-.037)
	var rig: Node3D = RIGS[who].instantiate()
	spine.add_child(rig)
	skeleton = rig.find_children("*","Skeleton3D",true,false)[0]
	neck = skeleton.find_bone("Neck")
	var eye_mesh := Kit.begin()
	var iris := Kit.begin()
	for side in [-1,1]:
		oval(eye_mesh,Vector3(.055*side,0,-.13),Vector3(.024,.011,.009),Color("d2b99a"))
		oval(iris,Vector3(.053*side,0,-.137),Vector3(.01,.011,.005),INK)
		oval(iris,Vector3(.053*side-.003,.004,-.142),Vector3(.003,.003,.002),LINEN)
		var brow := Node3D.new()
		head.add_child(brow)
		brows.append(brow)
		brow.position = Vector3(.057*side,.158,-.126)
		if who=="DOT": continue
		var brow_mesh := Kit.begin()
		Kit.limb(brow_mesh,Vector3(-.03*side,0,-.015),Vector3(.033*side,0,.018),.011,.007,7,hair)
		mount(brow,brow_mesh)
	head.add_child(eyes)
	eyes.position.y = .12
	eyes.add_child(pupils)
	if who!="DOT":
		mount(eyes,eye_mesh)
		mount(pupils,iris)
		pupils.get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if pose=="radio":
		var phones := Kit.begin()
		var last := Vector3(.185,.109,.014)
		for j in range(1,19):
			var a := PI*j/18.
			var next := Vector3(.185*cos(a),.109+.209*sin(a),.014)
			Kit.limb(phones,last,next,.017,.017,8,INK)
			last = next
		for s: float in [-1.,1.]:
			var ear := Vector3(s*.15,.104,.013)
			var out := Vector3.RIGHT*s
			Kit.limb(phones,ear-out*.026,ear+out*.033,.082,.085,14,INK)
			Kit.limb(phones,ear+out*.032,ear+out*.056,.074,.058,14,Color("32766e"))
			Kit.limb(phones,ear+out*.055,ear+out*.063,.038,.038,12,GOLD)
			for j in 3:
				var slot := ear+out*.064+Vector3.UP*.013*(j-1)
				Kit.beam(phones,slot+Vector3.FORWARD*.021,slot+Vector3.BACK*.021,.006,INK)
		mount(head,phones)
	jaw = Mouth.new(who)
	head.add_child(jaw)
	if who=="DOT": face_paint = preload("res://game/characters/dot_face.gd").build(self)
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
	if who == "DOT":
		cup = Node3D.new()
		elbows[0].add_child(cup)
		cup.position = Vector3(.187,.314,-.25)
		st = Kit.begin()
		Kit.limb(st,Vector3.DOWN*.07,Vector3.UP*.068,.061,.065,16,Color("e3ceb1"))
		Kit.limb(st,Vector3.UP*.068,Vector3.UP*.078,.068,.068,16,INK)
		for y in [-.035,.045]:
			Kit.beam(st,Vector3(-.055,y,0),Vector3(-.11,y,0),.014,LINEN)
		Kit.beam(st,Vector3(-.11,-.035,0),Vector3(-.11,.045,0),.014,LINEN)
		mount(cup,st)
		cup.hide()

# Rings run along the bone. Offset each compressed seam around the joint
# so cloth gathers diagonally on the inside of the bend.
func fabric(st: SurfaceTool, start: Vector3, end: Vector3, rings: Array, dye: Color, side: float) -> void:
	var axis := (end-start).normalized()
	var u := axis.cross(Vector3.RIGHT).normalized()
	var v := u.cross(axis)
	var prev := PackedVector3Array()
	for row: Array in rings:
		var ring := PackedVector3Array()
		for i in 16:
			var a := TAU*i/16.
			var radial := u*cos(a)+v*sin(a)*.93
			var pleat := sin(5*a+row[0]*4.)*.003 + sin(3*a)*.002
			var along: float = row[0]+row[2]*sin(a+row[0]*5.)*side
			ring.append(start.lerp(end,along)+radial*(row[1]+pleat))
		if not prev.is_empty():
			for i in 16:
				var j := (i+1)%16
				var normal := (ring[i]+ring[j])*.5-start
				normal -= axis*normal.dot(axis)
				Kit.quad(st,prev[i],prev[j],ring[j],ring[i],dye.darkened(row[3]),normal.normalized())
		prev = ring


func oval_arm(arm: Node3D, elbow: Vector3, wrist: Vector3, coat: Color, trim: Color, skin: Color) -> void:
	var st := Kit.begin()
	var side := signf(arm.position.x)
	oval(st,Vector3.ZERO,Vector3(.091,.088,.099),coat)
	fabric(st,Vector3.ZERO,elbow,[
		[0,.091,0,0],[.16,.098,.01,.04],[.23,.087,.024,.14],[.33,.091,.02,0],
		[.62,.079,.054,.04],[.71,.085,.055,0],[.77,.073,.04,.22],[.88,.082,.043,.04],[1,.073,0,.14]
	],coat,side)
	oval(st,elbow,Vector3(.078,.077,.078),coat.darkened(.12))
	oval(st,elbow+Vector3(.058*side,0,.019),Vector3(.024,.064,.055),trim.darkened(.23))
	mount(arm,st)
	var hinge := Node3D.new()
	arm.add_child(hinge)
	hinge.position = elbow
	elbows.append(hinge)
	wrist -= elbow
	elbow = Vector3.ZERO
	st = Kit.begin()
	fabric(st,elbow,wrist,[
		[0,.074,0,.1],[.07,.083,.04,.03],[.13,.071,.04,.24],[.22,.082,.05,.02],
		[.41,.076,.03,.06],[.57,.067,.04,.13],[.66,.073,.035,0],[.75,.061,.04,.23],[.84,.066,0,.04]
	],coat,side)
	Kit.limb(st,wrist.lerp(elbow,.21),wrist,.069,.055,14,trim)
	Kit.limb(st,wrist.lerp(elbow,.19),wrist.lerp(elbow,.15),.07,.069,14,trim.lightened(.23))
	var axis := (wrist-elbow).normalized()
	var across := Vector3.RIGHT.cross(axis).normalized()
	var inward := axis.cross(across)*-side
	oval(st,wrist.lerp(elbow,.11)-inward*.062,Vector3.ONE*.011,GOLD)
	if role == "DOT":
		skin = Color("4e3229")
		Kit.limb(st,wrist-axis*.026,wrist+axis*.03,.058,.049,12,skin)
	mount(hinge,st)
	var hand := Node3D.new()
	hinge.add_child(hand)
	hand.position = wrist
	wrists.append(hand)
	wrist = Vector3.ZERO
	st = Kit.begin()
	var palm := wrist+axis*.052
	Kit.limb(st,wrist,palm,.032,.04,12,skin)
	var basis := Basis(across,axis.cross(across),axis)
	Kit.box(st,Transform3D(basis,palm),Vector3(.076,.042,.063),skin)
	for i in 4:
		var root := palm+across*(i-1.5)*.019+axis*.026
		var length: float = [.069,.078,.073,.056][i]
		var knuckle := root+axis*length*.49+inward*(.005+i*.002)
		var tip := knuckle+axis*length*.32+inward*length*.30
		if role=="WALLY" and i==2 and side<0:
			Kit.limb(st,root.lerp(knuckle,.22),root.lerp(knuckle,.44),.013,.013,12,GOLD)
		oval(st,root,Vector3.ONE*.013,skin)
		Kit.limb(st,root,knuckle,.011,.01,8,skin)
		Kit.limb(st,knuckle,tip,.01,.009,8,skin)
		Kit.limb(st,tip,tip+inward*.017+axis*.005,.009,.006,8,skin.darkened(.09))
	var thumb := palm-across*.048+inward*.012
	Kit.limb(st,wrist+axis*.025,thumb,.024,.015,9,skin)
	Kit.limb(st,thumb,thumb+axis*.036+inward*.018,.016,.011,9,skin)
	mount(hand,st)
	hand.get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func perform(dt: float, speaking: bool, target: Vector3, mouth: Vector2) -> void:
	clock += dt
	var nervous := role == "WREN" and guarded
	# Wally takes a short sidestep to the counter and back. Each boot lifts in turn.
	var phase := fmod(clock,9.)
	var across := smoothstep(0.,1.,phase)-smoothstep(4.,5.,phase)
	var direction := 1. if phase<4. else -1.
	if pose=="stand": spine.position.x = .27*across
	for i in 2:
		var a := i*3
		if pose=="stand":
			var lag := .47 if (i==0)==(direction>0) else 0.
			var step := smoothstep(lag,lag+.53,phase-(0. if direction>0 else 4.))
			var lift := sin(step*PI)
			var travel := step if direction>0 else 1.-step
			legs.set_bone_pose_position(a,legs.get_bone_rest(a).origin+Vector3(.27*across,-.019*lift,0))
			var lean := .35*(travel-across)
			legs.set_bone_pose_rotation(a,Quaternion(Vector3.BACK,lean)*Quaternion(Vector3.RIGHT,.39*lift))
			legs.set_bone_pose_rotation(a+1,Quaternion(Vector3.RIGHT,-.78*lift))
			legs.set_bone_pose_rotation(a+2,Quaternion(Vector3.RIGHT,.39*lift)*Quaternion(Vector3.BACK,-lean))
		else:
			var tap := (.09 if nervous else .026)*sin(clock*(7. if nervous else 2.1)+i*PI)
			legs.set_bone_pose_rotation(a+1,Quaternion(Vector3.RIGHT,tap))
			legs.set_bone_pose_rotation(a+2,Quaternion(Vector3.RIGHT,-tap*.7))
	var ease := 1.0-exp(-dt*6)
	speech_weight = lerpf(speech_weight,float(speaking),ease)
	var gaze := spine.to_local(target)-head.position
	var turn := clampf(atan2(-gaze.x,-gaze.z),-.88,.88)
	# Eyes lead a turn. The driver keeps her attention on the road.
	var window := smoothstep(.55,.93,sin(clock*.68)) if look_out and not speaking and not alarm else 0.
	if role=="DOT":
		if not passenger: turn = clampf(turn,-.21,.21) if speaking else 0.
		elif not speaking: turn = lerpf(.19,-.84,window)
		else: turn = clampf(atan2(-gaze.x,-gaze.z),-1.16,1.16)
	elif role=="WREN" and not nervous:
		turn = lerpf(turn,-.72,window)
	glance = lerpf(glance,turn,1.-exp(-dt*19.))
	pupils.position.x = clampf((head.rotation.y-glance)*.014,-.007,.007)
	pupils.position.y = clampf(gaze.y*.002,-.003,.003) if speaking else -.001
	for i in 2:
		var gesture := speech_weight*sin(clock*4.1+i)
		var relaxed := .07*sin(clock*2.+i) if pose!="drive" else 0.
		wrists[i].rotation.z = (relaxed+gesture*.24) if pose!="drive" else 0.
		wrists[i].rotation.x = (.12*gesture if pose=="stand" else .08*sin(clock*5.) if pose=="radio" else 0.)
	head.rotation.y = lerp_angle(head.rotation.y,turn*.82+sin(clock*1.7)*.042,ease)
	head.rotation.x = lerpf(head.rotation.x,clampf(atan2(gaze.y,gaze.length()),-.29,.26)-(.15 if nervous else .04)+speech_weight*.061*sin(clock*5),ease)
	spine.rotation.x = lerpf(spine.rotation.x,-.08-(.19 if nervous else 0.0)+.018*sin(clock*2.4),ease)
	if role=="DOT" and passenger:
		spine.rotation.y = lerp_angle(spine.rotation.y,turn*.23*speech_weight,ease)
	else:
		spine.rotation.y = turn*.16 if pose!="drive" else 0.0
	for i in 2:
		var tension := .29 if alarm else -.26 if nervous else -.08 if role=="WALLY" else .035
		brows[i].rotation.z = (2*i-1)*(tension+sin(clock*2.8)*.082*speech_weight)
		brows[i].position.y = .157+speech_weight*.006*(1.0+sin(clock*4.1+i*.4))
	eyes.scale.y = clampf(absf(fmod(clock+blink_offset,3.71)-2.8)*18,.055,1)
	if face_paint:
		face_paint.set_shader_parameter("expression",Vector4(1.-eyes.scale.y,-pupils.position.x*2050.,-pupils.position.y*1600.,(brows[0].position.y-.157)*1800.))
		face_paint.set_shader_parameter("tension",brows[1].rotation.z)
	jaw.pose(dt,mouth if speaking else Vector2.ZERO)
	head.rotation.z = lerp_angle(head.rotation.z, .025*sin(clock*1.3)+speech_weight*.045*sin(clock*2.2),ease)
	if pose=="drive":
		var sip := smoothstep(.69,.97,sin(clock*.62)) if busy and passenger and not alarm and not speaking else 0.
		cup.visible = busy and passenger
		arms[0].rotation.x = lerpf(arms[0].rotation.x,lerpf(-.83,.46,sip) if passenger else 0.,ease)
		var fore := elbows[0]
		var mouth_target := head.transform * Vector3(-.025,-.026,-.246)
		var aim := arms[0].transform.affine_inverse()*mouth_target - fore.position
		var bend := Quaternion(cup.position.normalized(),aim.normalized())
		fore.quaternion = fore.quaternion.slerp(Quaternion.IDENTITY.slerp(bend,sip),ease)
		arms[1].rotation.x = lerpf(arms[1].rotation.x,-.83 if passenger else 0.,ease)
		cup.basis = (arms[0].basis*fore.basis).inverse()*Basis(Vector3.RIGHT,.46*sip)
		head.rotation.x -= .016*sip
	if pose=="radio":
		var tune := 0.5+.5*sin(clock*2.5)
		arms[0].rotation.x = -.57+.21*tune
		listen_weight = lerpf(listen_weight,1. if receiving else 0.,ease)
		var rest_arm := Quaternion.from_euler(Vector3(-.32-.29*tune,.25+.13*sin(clock*4.),0))
		var rest_fore := Quaternion(Vector3.RIGHT,-.25+.30*tune)
		elbows[0].rotation.y = -.18+.07*sin(clock*7.)
		if not speaking:
			head.rotation.x = lerpf(head.rotation.x,-.43,.17)
			head.rotation.y = lerpf(head.rotation.y,lerpf(.11*sin(clock*2),-.62,window),.22)
		# Solve shoulder and elbow for the near earcup in torso space.
		var upper := elbows[1].position
		var lower := wrists[1].position
		var goal := head.transform*Vector3(.26,.061,.012)-arms[1].position
		var axis := goal.normalized()
		var bend := Vector3(.7,-1.,-.64).slide(axis).normalized()
		var reach := lower.length()+.047
		var advance := (upper.length_squared()+goal.length_squared()-reach*reach)/(2.*goal.length())
		var joint := axis*advance+bend*sqrt(maxf(0.,upper.length_squared()-advance*advance))
		var raise := Quaternion(upper.normalized(),joint.normalized())
		var grip := Quaternion(lower.normalized(),(raise.inverse()*(goal-joint)).normalized())
		arms[1].quaternion = rest_arm.slerp(raise,listen_weight)
		elbows[1].quaternion = rest_fore.slerp(grip,listen_weight)
	skeleton.set_bone_pose_rotation(neck,head.quaternion)
	if pose=="stand":
		arms[1].rotation.x = .09+speech_weight*(.58+.25*sin(clock*3))
		arms[0].rotation.x = .08+.045*sin(clock*2)
		elbows[1].rotation.x = .21+speech_weight*.34
		spine.rotation.z = .025*sin(clock*1.37)
	if pose=="sit":
		arms[0].rotation.x = (.38 if nervous else .04)+speech_weight*.14*sin(clock*4)
		arms[1].rotation.x = .06+speech_weight*.17
