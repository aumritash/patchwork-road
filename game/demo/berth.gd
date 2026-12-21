extends RefCounted
## June and the Kid used the dry corner beside the shutter as living quarters.
const Kit := preload("res://game/world/mesh_kit.gd")
const Cab := preload("res://game/vehicle/cockpit.gd")
const Palette := ["245354","e5b775","984333","36787a","df8044","f2d7a1"]

static func quilt(parent:Node3D) -> MeshInstance3D:
	var st := Kit.begin()
	Kit.box(st,Transform3D(Basis(),Vector3(0,-.035,0)),Vector3(.78,.073,1.18),Color("6d3730"))
	for i in 6:
		for j in 9:
			var a := Vector3((i-3)*.13,0,(j-4.5)*.13)
			var b := a+Vector3.RIGHT*.13
			var c := b+Vector3.BACK*.13
			var d := a+Vector3.BACK*.13
			var fabric := Color(Palette[(i*5+j*2)%6])
			var lining := Color(Palette[(i+j*5+3)%6])
			var m := (a+c)*.5+Vector3.UP*(.009+.005*cos(i*3.+j))
			Kit.tri(st,a,b,m,fabric,Vector3.UP)
			Kit.tri(st,b,c,m,lining,Vector3.UP)
			Kit.tri(st,c,d,m,lining if j%2 else fabric,Vector3.UP)
			Kit.tri(st,d,a,m,fabric if j%2 else lining,Vector3.UP)
			if i==5:
				Kit.quad(st,b,c,c+Vector3.DOWN*.105,b+Vector3.DOWN*.105,lining,Vector3.RIGHT)
	for i in 25:
		var p := Vector3(.39,.002,-.565+i*.047)
		Kit.limb(st,p,p+Vector3.BACK*.026,.002,.002,5,Cab.BONE)
	return Cab.mesh(parent,"June's quilt",st)

static func build(h) -> void:
	var st := Kit.begin()
	var light := Kit.begin()
	var x := -5.57
	# A timber-lined berth, with a low ceiling below the ship's steel ribs.
	for j in 15:
		h._box(st,Vector3(-5.846,1.37,-9.83+.215*j),Vector3(.086,2.64,.211),"764733" if j%3 else "885037")
	for y in [.17,1.06,2.64]:
		h._box(st,Vector3(-5.77,y,-8.33),Vector3(.1,.09,3.33),"432923")
	h._box(st,Vector3(-5.17,2.74,-8.31),Vector3(1.87,.124,3.32),"673b28")
	h._box(st,Vector3(x,.264,-8.78),Vector3(.94,.45,2.09),"583523")
	h._solid(Vector3(x,.36,-8.77),Vector3(.95,.7,2.09))
	h._box(st,Vector3(x,.54,-8.79),Vector3(.92,.162,2.03),"cea675")
	var last := PackedVector3Array()
	for j in 13:
		var a := PI*j/12.
		var ring := PackedVector3Array()
		for k in 24:
			var b := TAU*k/24.
			var p := Vector3(signf(cos(b))*pow(absf(cos(b)),.53)*.37,0,signf(sin(b))*pow(absf(sin(b)),.53)*.22)
			ring.append(Vector3(x,.704-.084*cos(a),-9.47)+p*pow(maxf(0.,sin(a)),.54))
		if j>0:
			for k in 24:
				var next := (k+1)%24
				var face := ring[k]-Vector3(x,.704,-9.47)
				face.y *= 5.
				Kit.quad(st,last[k],last[next],ring[next],ring[k],Color("ecd8ae"),face)
				if j==6: Kit.beam(st,ring[k],ring[next],.007,Color("48827b"))
		last = ring
	for k in 2:
		h._box(st,Vector3(-5.09,.26,-9.28+k),Vector3(.04,.317,.92),"925431")
		h._box(st,Vector3(-5.045,.298,-9.28+k),Vector3(.057,.05,.18),"c38b49")
	h.quilt = quilt(h)
	h.quilt.position = Vector3(-5.463,.701,-8.378)
	h._target("quilt",h.quilt.position,"Pack June’s quilt for the spare bunk",2.55)
	# Framed window, net curtain and a valance sewn out of the same cloth.
	h._box(st,Vector3(-5.75,1.77,-8.82),Vector3(.12,1.06,1.63),"412c26")
	for j in 3:
		for k in 2:
			h._box(light,Vector3(-5.685,1.538+k*.48,-9.31+j*.49),Vector3(.025,.436,.454),"637d87" if k else "3b555e")
	for side in [-1,1]:
		for j in 6:
			h._box(st,Vector3(-5.61+.034*cos(j*3.),1.71,-8.82+side*(.579+j*.057)),Vector3(.064,1.31+.045*sin(j),.078),"a64931" if j%2 else "cf683d")
		h._box(st,Vector3(-5.56,1.52,-8.82+side*.72),Vector3(.077,.074,.359),"d09250")
	# Breakfast with one place still set and a chipped mug on the draining board.
	h._box(st,Vector3(-5.49,.45,-7.175),Vector3(.79,.84,.96),"2f5d59")
	h._solid(Vector3(-5.49,.45,-7.175),Vector3(.79,.9,.96))
	h._box(st,Vector3(-5.49,.905,-7.175),Vector3(.88,.083,.99),"b67546")
	var p := Vector3(-5.3,.949,-7.28)
	Kit.limb(st,p,p+Vector3.UP*.023,.153,.181,24,Cab.BONE)
	Kit.limb(st,p+Vector3.UP*.023,p+Vector3.UP*.026,.138,.138,24,Color("2b6b6a"))
	h._box(st,p+Vector3.UP*.05,Vector3(.14,.042,.114),"d69e57")
	for j in 2:
		var base := Vector3(-5.49+j*.231,.949,-6.921)
		Kit.limb(st,base,base+Vector3.UP*.142,.064,.074,16,Cab.BONE if j else Color("b94830"))
		Kit.limb(st,base+Vector3.UP*.142,base+Vector3.UP*.146,.066,.066,16,Cab.INK)
		for k in 10:
			var a := Vector3(.061,.081,0)+Vector3.RIGHT.rotated(Vector3.BACK,k*PI/10.-PI*.5)*.044
			var b := Vector3(.061,.081,0)+Vector3.RIGHT.rotated(Vector3.BACK,(k+1)*PI/10.-PI*.5)*.044
			Kit.limb(st,base+a,base+b,.009,.009,6,Cab.BONE)
	var pendant := Vector3(-5.26,1.974,-7.15)
	Kit.limb(st,pendant,pendant+Vector3.UP*.72,.015,.015,8,Cab.INK)
	Kit.limb(st,pendant,pendant+Vector3.UP*.249,.254,.087,20,Color("af4629"))
	Kit.limb(light,pendant-Vector3.UP*.03,pendant,.197,.23,20,Color("ffda8c"))
	h._glow(pendant+Vector3.DOWN*.17,2.43,Color("ffb061"),1.77)
	for j in 37:
		var dye:String = Palette[j%6] if j%9<3 else "7e392a"
		h._box(st,Vector3(-4.28,.058,-9.54+j*.082),Vector3(1.49,.018,.081),dye)
	# A fishing line carries the two photographs over the bench.
	Kit.beam(st,Vector3(-5.88,2.93,-5.62),Vector3(-2.7,2.88,-5.62),.014,Cab.INK)
	for j in 2:
		h._box(st,Vector3(-4.36+j*.41,2.86,-5.66),Vector3(.038,.147,.043),"d69d55")
	Cab.mesh(h,"The dry corner",st)
	Cab.mesh(h,"Port glass and pendant",light,true)
