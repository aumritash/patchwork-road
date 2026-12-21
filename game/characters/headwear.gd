extends RefCounted
const K := preload("res://game/world/mesh_kit.gd")
const INK := Color("271d22")
const IVORY := Color("efd9ac")
const RED := Color("962a27")

static func build(actor,st: SurfaceTool,skin: Color) -> void:
	var kid: bool = actor.role=="WREN"
	if kid: _wren(actor,st)
	else: _wally(actor,st)

# Tapered locks with an ink shadow along the underside.
static func lock(st: SurfaceTool,p: Vector3,c: Vector3,end: Vector3,r: float,color: Color) -> void:
	var last := PackedVector3Array()
	var axis := Vector3.RIGHT
	for j in 9:
		var t := j/8.
		var q := p.bezier_interpolate(p.lerp(c,.8),c,end,t)
		var direction := p.bezier_derivative(p.lerp(c,.8),c,end,t).normalized()
		if j==0 and absf(axis.dot(direction))>.95: axis = Vector3.UP
		axis = axis.slide(direction).normalized()
		var cross := direction.cross(axis)
		var radius := r*maxf(.004,pow(1.-t*t,.68))
		var ring := PackedVector3Array()
		for i in 8:
			var a := TAU*i/8.
			ring.append(q+(axis*cos(a)+cross*sin(a))*radius)
		if j>0:
			for i in 8:
				var k := (i+1)%8
				var shade := color.lightened(.085) if i==1 else color.darkened(.23) if i==5 else color
				K.quad(st,last[i],last[k],ring[k],ring[i],shade,ring[i]-q)
		last = ring

static func _wren(actor,st: SurfaceTool) -> void:
	var auburn := Color("803720")
	actor.oval(st,Vector3(0,.18,.033),Vector3(.124,.136,.133),Color("361c1d"))
	actor.oval(st,Vector3(0,.242,-.043),Vector3(.12,.073,.108),auburn)
	for i in 30:
		var a := float(i)*TAU/30.
		var p := Vector3(.081*sin(a),.263,.046+.074*cos(a))
		var q := Vector3(.139*sin(a),.155,.048+.132*cos(a))
		var tail := Vector3(.096*sin(a+.24),.029+.025*sin(5.*a),.059+.091*cos(a+.24))
		lock(st,p,q,tail,.031,Color("391d1d").lerp(auburn,.55+.45*sin(2.*i)))
		if i%2==0:
			var lift := Vector3(.017*sin(a),.005,.017*cos(a))
			lock(st,p+lift,q+lift*2.,tail+Vector3(.014*cos(a),-.014,.011*sin(a)),.006,auburn.lightened(.072))
	for s: float in [-1.,1.]:
		for i in 8:
			var p := Vector3(-.028,.286-.005*i,-.079-.008*i)
			var q := Vector3(s*(.073+.006*i),.308-.012*i+.009*sin(i*4.),-.12+.004*i)
			var tail := Vector3(s*(.115+.012*sin(i)),.218-i*.014,-.026-i*.008)
			lock(st,p,q,tail,.023-.0009*i,auburn.lightened(.025*((i+1)%3)))
		for j in 3:
			lock(st,Vector3(.098*s,.207,-.047+j*.014),Vector3(.118*s,.154,-.072+j*.013),Vector3(.094*s,.072+j*.015,-.059+j*.008),.013,auburn)
	for j in 3:
		lock(st,Vector3(-.056+j*.017,.266,-.122),Vector3(.009+j*.022,.236,-.171),Vector3(.025+j*.024,.159+j*.016,-.146+j*.012),.012-j*.001,Color("723124"))
	for s: float in [-1.,1.]:
		for i in 4:
			var x := s*(.096+.004*i)
			lock(st,Vector3(x,.166,.05),Vector3(x*1.17,.08,.071),Vector3(x*1.06,.008+i*.011,.015),.014,auburn.darkened(.08*i))
	# Two scavenged brass hair clips.
	for j in 2:
		var p := Vector3(-.084,.204+.012*j,-.112)
		K.limb(st,p,p+Vector3(-.023,.008,.032),.0035,.0035,6,Color("e8a944"))

static func _wally(actor,st: SurfaceTool) -> void:
	var grey := Color("b89c81")
	actor.oval(st,Vector3(0,.168,.041),Vector3(.126,.121,.124),grey)
	for s: float in [-1.,1.]:
		for i in 14:
			var t:=i/13.
			var a:=t*1.78-.31
			var root:=Vector3(s*.11*cos(a),.216,.028+.118*sin(a))
			var control:=Vector3(s*.132*cos(a+.09),.142+.013*cos(i*3.),.028+.166*sin(a+.09))
			var tip:=Vector3(s*.108*cos(a+.43),.072+.036*cos(a*1.8)+.013*sin(i*3.56),.039+.108*sin(a+.43))
			lock(st,root,control,tip,.019,grey.lightened(.05*(i%3)))
		for j in 8:
			var u:=j/7.
			var root:=Vector3(s*(.002+u*.012),.048-u*.011,-.158)
			var tip:=Vector3(s*(.061-.021*u),.023+.013*u+.002*sin(j*3.),-.129-.013*u)
			lock(st,root,Vector3(s*.046,.047-.014*u,-.151),tip,.0036,grey.lightened(.09*(j%3)))
		for j in 5:
			lock(st,Vector3(.107*s,.106,.008*j-.026),Vector3(.114*s,.078,.008*j-.019),Vector3(.103*s,.045+j*.003,-.047+.009*j),.009,grey)
		# Thin frames sit clear of the brow and the bridge of the nose.
		var centre := Vector3(s*.053,.119,-.154)
		for i in 28:
			var a := TAU*i/28.
			var b := TAU*(i+1)/28.
			var p := Vector3(.0415*cos(a),.036*sin(a),s*.009*cos(a))
			var q := Vector3(.0415*cos(b),.036*sin(b),s*.009*cos(b))
			K.limb(st,centre+p,centre+q,.0021,.0021,7,Color("48312a"))
			if i in [3,4,5]: K.limb(st,centre+p+Vector3.FORWARD*.002,centre+q+Vector3.FORWARD*.002,.0011,.0011,5,IVORY)
		K.limb(st,centre+Vector3(s*.041,0,.009),Vector3(s*.119,.139,.0),.003,.002,6,INK)
		K.limb(st,centre+Vector3(s*.04,0,.009),centre+Vector3(s*.044,.001,.01),.005,.005,6,Color("c68a40"))
	K.limb(st,Vector3(-.014,.127,-.164),Vector3(.014,.127,-.164),.003,.003,8,INK)
	# Van livery, double piping and a little ice cream badge.
	actor.loft(st,[[.197,.127,.151,-.004],[.224,.134,.16,-.005],[.248,.139,.161,-.006],[.292,.124,.147,0],[.306,.092,.111,.006],[.311,0.,0.,.008]],IVORY,26)
	actor.loft(st,[[.197,.129,.153,-.004],[.215,.136,.161,-.005],[.222,.136,.162,-.005]],RED,26)
	actor.oval(st,Vector3(0,.2,-.143),Vector3(.122,.009,.076),Color("6b2928"))
	actor.oval(st,Vector3(0,.205,-.145),Vector3(.119,.006,.075),RED)
	K.limb(st,Vector3(0,.225,-.169),Vector3(0,.251,-.17),.002,.012,7,Color("ae5f29"))
	actor.oval(st,Vector3(0,.257,-.17),Vector3(.015,.013,.009),RED)

# Helix, scapha, antihelix and concha cut from one warped, cupped surface.
static func ears(st:SurfaceTool,skin:Color) -> void:
	for side in [-1.,1.]:
		var rows:=[[-.006,.04,.43],[-.004,.32,.52],[.005,.47,.73],[.009,.56,1.11],[.005,.68,.8],[.013,.8,1.11],[.014,.87,1.13],[.008,1.,.98],[-.011,.99,.83],[-.022,.45,.71],[-.021,0.,.62]]
		var old:=PackedVector3Array()
		for row in rows:
			var ring:=PackedVector3Array()
			for i in 32:
				var a:=TAU*i/32.
				var v:float=sin(a)*row[1]
				var u:float=cos(a)*row[1]*(.88+.15*v)
				var x:float=.104+row[0]+.007*u+.003*v
				ring.append(Vector3(side*x,.101+v*.038,.024*u+.008*v-.007))
			if not old.is_empty():
				for i in 32:
					var j:=(i+1)%32
					var n:=Vector3(side,0,-.41)
					var ink:=skin*float(row[2])
					ink.a = 1.
					K.quad(st,old[i],ring[i],ring[j],old[j],ink,n if row[0]>=-.006 else -n)
			old=ring
		lock(st,Vector3(.112*side,.088,-.016),Vector3(.121*side,.103,-.024),Vector3(.112*side,.116,-.013),.0053,skin.lightened(.09))
