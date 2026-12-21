extends SceneTree
## Front landmarks measured on the 1254 px paint sheets. Depth is in mm.
## Each row is y, half-width, mid-face depth, depth at the side of the jaw.
const ROWS := [
	[-55,310,80,0],[0,365,104,0],[80,398,123,0],[180,410,135,0],
	[315,405,140,0],[395,399,141,0],[455,401,141,0],[487,406,136,0],
	[513,410,134,0],[538,413,134,0],[565,414,134,0],[602,416,137,0],
	[650,415,138,0],[700,407,139,0],[742,398,139,0],[779,390,140,0],
	[805,385,140,0],[830,380,143,0],[865,374,146,1],[902,371,148,3],
	[923,368,149,6],[946,363,149,10],[978,354,149,14],[1020,329,144,21],
	[1058,289,140,31],[1110,226,143,48],[1160,169,142,70],
	[1190,125,138,86],[1210,88,131,97],[1220,49,123,104],[1226,1,114,113]
]
const N := 112
static func paint_pixel(role: String,x: float,y: float,lip: float) -> Vector2:
	var mouth := bell((y-946.)/100.)
	if role=="WREN":
		return Vector2(632.+x*(1.015-.1*smoothstep(715.,951.,y)),y+16.*bell((y-680.)/400.)+mouth*(-3.-11.*lip*lip-11.*lip))
	if role=="WALLY":
		var beard := smoothstep(840.,1200.,y)
		return Vector2(632.+x*(1.035+.46*beard),y-lerpf(54.,67.,smoothstep(550.,920.,y))+55.*beard+mouth*10.*lip*lip)
	var edge := 942.-13.*lip-14.*lip*lip-9.*pow(maxf(0.,lip),8.)
	return Vector2(627.+x,y+(edge-946.)*bell((y-946.)/95.)*bell(x/305.))

static func width(role: String,y: float) -> float:
	if role=="WALLY": return 1.04-.02*bell((y-805.)/135.)+.16*smoothstep(925.,1200.,y)
	if role=="WREN": return 1.01+.022*bell((y-710.)/140.)-.049*smoothstep(855.,1170.,y)
	return 1.

static func bell(x: float) -> float:
	return exp(-x*x)

static func depth(x: float,y: float,r: Array) -> float:
	var u := absf(x)/float(r[1])
	var a := absf(x)
	var z := lerpf(r[3],r[2],pow(maxf(0.,1.-u*u),.46))
	# Orbital rim, cheek, muzzle and a rounded nasal bridge with flared wings.
	z += (10.*bell((y-434.)/51.)-9.*bell((y-527.)/56.))*bell((a-207.)/127.)
	z += 10.*bell((a-212.)/78.)*bell((y-536.)/36.)
	z += 12.*bell((a-251.)/122.)*bell((y-642.)/94.)
	z += 6.*bell((a-127.)/90.)*bell((y-882.)/115.)
	z += (19.*bell((y-627.)/158.)+29.*bell((y-729.)/66.))*bell(x/75.)
	z += 18.*bell((a-92.)/34.)*bell((y-759.)/40.)
	z += 5.*bell((y-904.)/32.)*bell(x/155.)+7.*bell((y-981.)/37.)*bell(x/141.)
	return z

# Subdivide anatomical stations with non-uniform cubic tangents. Retain the
# exact vermilion seam, so every expression shares the same index buffer.
static func sections() -> Array:
	var out := []
	for i in ROWS.size()-1:
		var a:Array=ROWS[maxi(i-1,0)]
		var b:Array=ROWS[i]
		var c:Array=ROWS[i+1]
		var d:Array=ROWS[mini(i+2,ROWS.size()-1)]
		var h:float=c[0]-b[0]
		var n:=ceili(h/(9. if b[0]>375 and b[0]<1050 else 19.))
		for j in n:
			var t:=float(j)/n
			var row:=[b[0]+h*t]
			for k in range(1,4):
				var s0:float=h*(c[k]-a[k])/(c[0]-a[0])
				var s1:float=h*(d[k]-b[k])/(d[0]-b[0])
				row.append(lerpf(b[k],c[k],t*t*(3.-2.*t))+t*(1.-t)*((1.-t)*s0-t*s1))
			out.append(row)
	out.append(ROWS.back())
	return out

static func model(role:String,x:float,y:float) -> float:
	var a:=absf(x)
	var w:=role=="WALLY"
	var kid:=role=="WREN"
	var z:=0.
	var eye:float=204. if not w else 186.
	var e:float=(a-eye)/100.
	var arc:=clampf(1.-e*e,0.,1.)
	var level:=543.-e*9.
	# Supraorbital ridge and tarsal plates wrapped round the eyeball.
	z-=4.7*bell(e/1.34)*bell((y-533.)/77.)
	z+=6.6*bell(e/.84)*bell((y-543.)/55.)
	z+=2.9*bell((y-level+40.*arc)/14.)*arc
	z-=1.8*bell((y-level+62.*arc)/13.)*arc
	z+=2.4*bell((y-level-22.*arc)/14.)*arc
	z+=(3.2 if w else 1.5)*bell((y-590.+12.*e)/16.)*bell(e)
	z+=(5. if w else 2.3)*bell((y-428.+23.*e)/41.)*bell(e)
	# Zygoma, buccal hollow and masseter. Different silhouettes in profile.
	z+=(5.6 if kid else 3.2)*bell((a-254.)/111.)*bell((y-721.)/119.)
	z-=(4. if w else 1.7)*bell((a-286.)/78.)*bell((y-828.)/103.)
	z+=4.2*bell((a-276.)/74.)*bell((y-976.)/103.)
	# Lateral cartilage, soft tip, columella, nostril recesses and alar crease.
	var tip:=732. if w else 714. if kid else 723.
	var width_nose:=66. if w else 73. if kid else 88.
	z-=14.*bell(x/75.)*bell((y-729.)/66.)
	z+=12.*bell(x/width_nose)*bell((y-tip)/87.)
	z+=8.4*bell(x/(width_nose*.8))*bell((y-tip-13.)/48.)
	z-=7.*bell(x/93.)*bell((y-803.)/31.)
	z+=6.*bell(x/24.)*bell((y-787.)/25.)
	z-=6.5*bell((a-58.)/24.)*bell((y-783.+(a-54.)*.26)/16.)
	z-=3.4*bell((a-123.)/15.)*bell((y-761.)/42.)
	z+=3.*bell((a-77.)/32.)*bell((y-751.)/52.)
	z-=(4.6 if w else 2.)*bell((a-144.-.31*(y-822.))/24.)*bell((y-860.)/95.)
	# Philtrum and double peak of the upper lip. Hollow beneath the lower lip.
	z+=2.1*bell((a-29.)/17.)*bell((y-852.)/45.)
	z-=1.8*bell(x/19.)*bell((y-854.)/45.)
	z+=4.5*bell((a-51.)/53.)*bell((y-914.)/24.)
	z-=3.*bell(x/166.)*bell((y-944.)/14.)
	z+=4.1*bell(x/112.)*bell((y-976.)/24.)
	z-=6.*bell(x/134.)*bell((y-1037.)/31.)
	z+=(6. if w else 2.)*bell(x/106.)*bell((y-1123.)/62.)
	return z

static func surface(role: String,gap: float,rounding: float,pose:String) -> Array:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var info := PackedVector2Array()
	var rings := 0
	var lip_start := 0
	for r in sections():
		var seam: bool = r[0]==946
		if seam: lip_start = v.size()
		for step in (6 if seam else 1):
			for j in N+1:
				var x := float(r[1])*sin(PI*(float(j)/N-.5))
				var span := 147. if role=="WREN" else 192. if role=="WALLY" else 186.
				var lip := clampf((x-(12. if role=="DOT" else 0.))/span,-1.,1.)
				var weight := maxf(0.,1.-lip*lip)
				var y := float(r[0])
				var pixel := paint_pixel(role,x,y,lip)
				if role=="DOT": y = pixel.y
				var f := float([0.,.08,.26,.78,.94,1.][step]) if seam else float(r[0]>946.)
				var d := depth(x,y,r)+model(role,x,y)
				if role=="WREN":
					d += 3.4*bell((absf(x)-236.)/91.)*bell((y-671.)/83.)
					d -= 11.*bell(x/101.)*bell((y-728.)/78.)
				elif role=="WALLY":
					d += 5.*bell(x/73.)*bell((y-707.)/102.)+8.*bell(x/177.)*bell((y-860.)/47.)
					d -= 9.*bell((absf(x)-259.)/85.)*bell((y-778.)/101.)
				if role=="DOT":
					d += 3.8*bell((absf(x)-247.)/109.)*bell((y-604.)/81.)
					d += 4.2*bell(x/129.)*bell((y-1110.)/62.)
				var p := Vector3(-x*width(role,y)*.000245,.123-(y-535.)*.000245,-d*.001)

				var cheeks:=bell((absf(x)-238.)/111.)*bell((y-690.)/120.)
				var brow:=bell((absf(x)-164.)/148.)*bell((y-438.)/82.)
				var corner:=bell((absf(x)-span)/69.)*bell((y-943.)/61.)
				var lid:=bell((absf(x)-201.)/97.)*bell((y-515.)/38.)
				match pose:
					"Smile":
						p+=Vector3(-signf(x)*corner*.006,.011*corner+.005*cheeks,-.003*cheeks+.003*corner)
					"Guard":
						p.y+=.007*brow*clampf((220.-absf(x))/104.,-1.,1.)-.005*corner
						p.z-=.004*brow
					"Blink":
						p.y-=.0068*lid
						p.z+=.002*lid
					"Lift":
						p.y+=.006*brow
						p.z-=.002*brow
				# Keep the jaw asymmetry slight but readable at conversation distance.
				p.y+=.0015*signf(x)*corner*(1. if role=="DOT" else -.58)
				p.z+=.002*signf(x)*cheeks
				var mouth := bell((y-940.)/128.)
				p.x *= 1.-.36*rounding*mouth*weight
				p.z -= .009*rounding*mouth*weight
				p.y += gap*(.0035-.023*f)*weight*mouth
				p.y -= .009*gap*smoothstep(952.,1110.,y)*(1.-smoothstep(225.,386.,absf(x)))
				p.z += .006*gap*smoothstep(992.,1200.,y)
				if seam and step in [1,2,3,4]:
					p.z += .004*gap*weight
				v.append(p)
				uv.append(pixel/1254.)
				info.append(Vector2(f,weight))
				if rings>0 and j>0:
					var i := v.size()-1
					index.append_array(PackedInt32Array([i-N-2,i-N-1,i,i-N-2,i,i-1]))
			rings += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = index
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = info
	var normals := PackedVector3Array()
	for i in v.size():
		var left := i if i%(N+1)==0 else i-1
		var right := i if i%(N+1)==N else i+1
		var up := maxi(0,i-(N+1)) if i>N else i
		var down := i+N+1 if i+N+1<v.size() else i
		# Use adjacent skin normals across the split, even when the lips meet.
		if i>=lip_start and i<lip_start+6*(N+1):
			up = lip_start-(N+1)+i%(N+1)
			down = lip_start+6*(N+1)+i%(N+1)
		normals.append((v[down]-v[up]).cross(v[right]-v[left]).normalized())
	arr[Mesh.ARRAY_NORMAL] = normals
	return arr


func _initialize() -> void:
	for role in ["DOT","WALLY","WREN"]:
		var neutral := surface(role,0.,0.,"")
		var mesh := ArrayMesh.new()
		mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		var targets:Array[Array] = []
		for pose in ["Speak","Purse","Smile","Guard","Blink","Lift"]:
			var src := surface(role,1. if pose=="Speak" else .74 if pose=="Purse" else 0.,float(pose=="Purse"),pose)
			for slot in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX]: src[slot]=null
			mesh.add_blend_shape(pose)
			targets.append(src)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,neutral,targets)
		var file:="res://assets/models/%s_portrait.res"%role.to_lower()
		if ResourceSaver.save(mesh,file,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
		print(role," ",neutral[Mesh.ARRAY_VERTEX].size()," points, ",mesh.get_blend_shape_count()," shapes")
	quit()
