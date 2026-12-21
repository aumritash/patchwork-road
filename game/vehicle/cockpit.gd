extends RefCounted
## All positions are local to the coachwork, before Marge's world scale.
const Kit := preload("res://game/world/mesh_kit.gd")
const INK := Color("182129")
const BONE := Color("ffebba")
const BRASS := Color("c49454")
const ORANGE := Color("ff5b27")
const SWEEP := PI*2./3.
const MAX_KMH := 100.
const AXIS := Basis(Vector3.RIGHT,-.64)
const WHEEL := Vector3(-.55,2.42,-3.78)


static func mesh(parent: Node3D, id: String, st: SurfaceTool, lit := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = id
	part.mesh = Kit.finish(st,Kit.glow() if lit else null)
	parent.add_child(part)
	return part


static func legend(parent: Node3D, title: String, at: Vector3, height: float, ink: Color) -> Label3D:
	var label := Label3D.new()
	label.text = title
	label.font_size = 64
	label.pixel_size = height/49.
	label.position = at
	label.modulate = ink
	label.outline_size = 0
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.alpha_scissor_threshold = .32
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	parent.add_child(label)
	return label


static func instruments(body: Node3D) -> void:
	var dials := Node3D.new()
	dials.name = "Dials"
	dials.transform = Transform3D(Basis(Vector3.RIGHT,-.45),Vector3(-.55,2.37,-4.02))
	body.add_child(dials)
	var plate := Node3D.new()
	plate.name = "Panel"
	plate.transform = dials.transform
	body.add_child(plate)
	var st := Kit.begin()
	Kit.box(st,Transform3D(Basis(),Vector3(0,0,.074)),Vector3(.585,.219,.024),INK)
	for i in 3:
		var speed := i==1
		var c := Vector3((i-1)*.184,.046 if speed else .006,.09)
		var r := .102 if speed else .069
		for layer in 4:
			var pos := c+Vector3.BACK*layer*.003
			var radius: float = r+[.012,.007,.003,0.][layer]
			Kit.limb(st,pos,pos+Vector3.BACK*.0032,radius,radius,48,[INK,BRASS,INK,BONE if speed else Color("24363a")][layer])
		c.z += .014
		var ink := INK if speed else BONE
		if not speed:
			for s in [-1.,1.]:
				var mark := Vector3.UP.rotated(Vector3.BACK,-s*SWEEP)
				var letter := ("E" if s<0. else "F") if i==0 else ("–" if s<0. else "+")
				legend(plate,letter,c+mark*r*.64+Vector3.BACK*.004,.012,ink)
		var divisions := 20 if speed else 8
		for j in divisions+1:
			var a := lerpf(SWEEP,-SWEEP,float(j)/divisions)
			var ray := Vector3.UP.rotated(Vector3.BACK,a)
			var mark := ORANGE if (speed and j>=17) or (not speed and j<=1) else ink
			Kit.beam(st,c+ray*r*(.81 if j%2==0 else .89),c+ray*r*.97,.0045 if j%2==0 else .0026,mark)
			if speed and j%4==0:
				legend(plate,str(j*5),c+ray*r*.63+Vector3.BACK*.003,.021,ink)
		if speed:
			legend(plate,"KM/H",c+Vector3(0,-.023,.003),.014,INK)
		else:
			legend(plate,"FUEL" if i==0 else "BATT",c+Vector3(0,-.026,.003),.014,BONE)
			legend(plate,"100",c+Vector3((1-i)*.012,.018,.022),.021,BONE).name = "Fuel" if i==0 else "Battery"
		var needle := Kit.begin()
		Kit.limb(needle,Vector3.DOWN*.016,Vector3.UP*r*.84,.006,.0025,7,Color("c9321a") if speed else Color("ffc04c"))
		Kit.limb(needle,Vector3.ZERO,Vector3.BACK*.009,.012,.010,12,INK if speed else BRASS)
		mesh(dials,"Pointer%d"%i,needle,true).position = c+Vector3.BACK*.009
	mesh(plate,"Enamel",st,true)
	# A single angled service panel above the receiver. Window placement
	# is shared by the trip counter, coolant thermometer and tell-tales.
	var pod := Node3D.new()
	pod.name = "ServicePanel"
	body.add_child(pod)
	pod.transform = Transform3D(Basis(Vector3.UP,-.4)*Basis(Vector3.RIGHT,-.255),Vector3(.014,2.562,-4.081))
	var casing := Kit.begin()
	# Two feet carry the recorder to the dash behind the existing receiver.
	for x in [-.147,.147]:
		var base := Vector3(x,-.28,-.13)
		Kit.beam(casing,base,Vector3(x,-.107,-.066),.031,INK)
		Kit.box(casing,Transform3D(Basis(),base),Vector3(.073,.03,.156),INK)
		Kit.limb(casing,base+Vector3.UP*.012,base+Vector3.UP*.023,.01,.01,8,BRASS)
	Kit.box(casing,Transform3D(Basis(),Vector3(0,-.028,-.048)),Vector3(.407,.218,.103),Color("302e2c"))
	Kit.box(casing,Transform3D(Basis(),Vector3(0,.081,-.022)),Vector3(.422,.016,.161),Color("513832"))
	Kit.box(casing,Transform3D(Basis(),Vector3(0,-.027,.006)),Vector3(.39,.193,.014),Color("465353"))
	for x in [-.182,.182]:
		for y in [-.113,.057]:
			var pt := Vector3(x,y,.014)
			Kit.limb(casing,pt,pt+Vector3.BACK*.005,.006,.006,8,BRASS)
			Kit.beam(casing,pt+Vector3(-.003,0,.006),pt+Vector3(.003,0,.006),.001,INK)
	for x in [-.089,.089]:
		Kit.box(casing,Transform3D(Basis(),Vector3(x,.017,.016)),Vector3(.167,.041,.009),Color("0b161a"))
	legend(pod,"TRIP   km",Vector3(-.089,.052,.021),.015,BONE)
	legend(pod,"COOLANT",Vector3(.089,.052,.021),.015,BONE)
	for i in 3:
		var x := (i-1)*.112
		legend(pod,["BEAM","HULL %","GEAR"][i],Vector3(x,-.029,.021),.015,BONE)
		Kit.box(casing,Transform3D(Basis(),Vector3(x,-.076,.016)),Vector3(.099,.056,.01),Color("091314"))
		var label := legend(body,"–",Vector3.ZERO,.028,BONE)
		label.name = ["BeamLamp","HullLamp","GearLamp"][i]
		label.transform = pod.transform*Transform3D(Basis(),Vector3(x,-.076,.023))
	mesh(pod,"Bezel",casing)
	# The hand reaches the beam switch on the left of the column.
	legend(body,"LIGHTS",Vector3(-.99,2.38,-3.952),.017,BONE)


static func grip(parent: Node3D, s: float) -> void:
	var st := Kit.begin()
	var leather := Color("a85b36")
	var seam := Color("572f28")
	var pad := Color("d88d4d")
	# Palm faces the hoop. Four articulated fingers curl from the back of
	# the glove around the outer edge, with the thumb hooked on the inside.
	Kit.limb(st,Vector3(.013*s,-.061,.064),Vector3(.012*s,.025,.031),.038,.045,10,leather)
	for i in 4:
		var y := .038-i*.024
		var r := .013 if i<3 else .0105
		var joint := Vector3(.031*s,y,.025)
		var tip := Vector3(.029*s,y,-.021)
		Kit.limb(st,Vector3(.003*s,y-.012,.047),joint,r,r*1.1,8,pad)
		Kit.limb(st,joint,tip,r*1.1,r,8,leather)
		Kit.limb(st,tip,Vector3(.002*s,y,-.029),r,r*.8,8,seam)
		Kit.limb(st,joint,joint+Vector3.FORWARD*.004,r*1.16,r*1.16,8,seam)
	# Padded knuckles with a separate piped seam on each finger.
		var ridge := Vector3(.028*s,y,.061)
		var fold := Vector3(-.009*s,y-.015,.089-absf(y)*.27)
		Kit.limb(st,fold,ridge,.010,.0115,8,Color("bc7140") if i%2 else Color("ae6135"))
		Kit.limb(st,fold,fold.lerp(ridge,.12),.0105,.011,8,seam)
	var base := Vector3(-.009*s,-.028,.047)
	var knuckle := Vector3(-.031*s,.012,.036)
	Kit.limb(st,base,knuckle,.022,.018,9,pad)
	Kit.limb(st,knuckle,Vector3(-.024*s,.047,.008),.018,.012,9,leather)
	# Riveted wrist strap, worn knuckle seams and a thumb gusset.
	for i in 3:
		var y := .026-i*.024
		Kit.beam(st,Vector3(.008*s,y-.011,.077),Vector3(.04*s,y,.061),.003,seam)
	Kit.limb(st,Vector3(.013*s,-.07,.072),Vector3(.013*s,-.045,.058),.045,.044,10,seam)
	Kit.limb(st,Vector3(.028*s,-.059,.103),Vector3(.028*s,-.059,.111),.008,.007,8,BRASS)
	for i in 5:
		var p := Vector3(s*(i-2)*.01,-.049,.105-absf(i-2)*.003)
		Kit.beam(st,p,p+Vector3.RIGHT*.005,.0026,BONE)
	# The inset patch sits on the back of the work glove.
	var patch := Transform3D(Basis(Vector3.RIGHT,.44),Vector3(.007*s,-.028,.089))
	Kit.box(st,patch,Vector3(.054,.028,.006),seam)
	for i in 3:
		var start := Vector3(-.017+i*.012,-.008,.004)
		Kit.beam(st,patch*start,patch*(start+Vector3(.009,.016,0)),.004,BRASS)
	var glove := mesh(parent,"Glove",st)
	glove.transform = Transform3D(AXIS*Basis(Vector3.BACK,s*.26), WHEEL+AXIS*Vector3(s*.234,.062,0))


static func horn_badge(wheel: Node3D) -> void:
	var st := Kit.begin()
	var center := WHEEL+AXIS.z*.067
	for s in [-1.,1.]:
		for i in 3:
			var a := center+AXIS*Vector3(.007*s,.006-i*.008,0)
			Kit.beam(st,a,a+AXIS*Vector3((.028-.006*i)*s,.009,0),.004,BRASS)
	Kit.box(st,Transform3D(AXIS*Basis(Vector3.BACK,PI*.25),center),Vector3(.016,.016,.004),BONE)
	mesh(wheel,"Wings",st,true)


static func arms() -> Node3D:
	var root := Node3D.new()
	root.name = "FPArms"
	for s in [-1.,1.]:
		var arm := Node3D.new()
		root.add_child(arm)
		grip(arm,s)
		var upper := Kit.begin()
		Kit.limb(upper,Vector3.ZERO,Vector3.FORWARD,.087,.071,10,Color("695340"))
		mesh(arm,"Upper",upper)
		var sleeve := Kit.begin()
		for band in [[-.07,.64,.072,.057,"71604b"],[.61,.69,.06,.061,"483c36"],[.68,.88,.063,.055,"b1442d"],[.87,.91,.056,.055,"e3a04d"],[.9,1.04,.053,.039,"693727"]]:
			Kit.limb(sleeve,Vector3.FORWARD*band[0],Vector3.FORWARD*band[1],band[2],band[3],10,Color(band[4]))
		mesh(arm,"Sleeve",sleeve)
	root.visible = false
	pose(root)
	return root


static func span(part: Node3D, a: Vector3, b: Vector3) -> void:
	var v := b-a
	part.transform = Transform3D(Basis.looking_at(v)*Basis.from_scale(Vector3(1,1,v.length())),a)


static func pose(root: Node3D, action := "", weight := 0., phase := 0., lever := Vector3.ZERO) -> void:
	# Cancel wheel rotation at the shoulders. Solve each elbow in body space.
	var inv := root.transform.affine_inverse()
	for i in 2:
		var arm := root.get_child(i) as Node3D
		var s := -1. if i==0 else 1.
		var glove := arm.get_child(0) as Node3D
		var grip_pose := Transform3D(AXIS*Basis(Vector3.BACK,s*.26),WHEEL+AXIS*Vector3(s*.234,.062,0))
		var target := root.transform*grip_pose
		match action:
			"horn":
				if i==1: target.origin = WHEEL+AXIS.z*.099
			"light":
				if i==0: target.origin = Vector3(-.997,2.314,-3.814)
			"key":
				if i==1:
					target.origin = Vector3(-.26,2.26,-3.806)
					target.basis = Basis(Vector3.BACK,-.9*weight)
			"brake":
				if i==1: target.origin = Vector3(-.197,2.065+.17*sin(phase*PI),-3.68)
			"shift":
				if i==1: target.origin = lever+Vector3(.025,.054,.031)
			"rest":
				if i==1: target.origin = Vector3(-.305,2.06,-3.51)
			"warm":
				target.origin = Vector3(-.55+s*.047,2.54+s*.042*sin(phase*22.),-3.556)
				target.basis = Basis(Vector3.UP,-s*1.2)
			"brace":
				target.origin -= AXIS.z*.012
		glove.transform = grip_pose.interpolate_with(inv*target,weight)
		var shoulder := Vector3(-.55+s*.206,2.535,-3.155)
		var wrist: Vector3 = root.transform*(arm.get_child(0).transform*Vector3(.013*s,-.06,.065))
		var reach := wrist-shoulder
		var bend := Vector3(s*.48,-1.,.12).slide(reach.normalized()).normalized()
		var elbow := shoulder+reach*.5+bend*sqrt(maxf(.001,.36*.36-reach.length_squared()*.25))
		span(arm.get_child(1),inv*shoulder,inv*elbow)
		span(arm.get_child(2),inv*elbow,inv*wrist)
