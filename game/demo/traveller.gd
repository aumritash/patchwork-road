extends Node3D
## Render in world space. The cabin collision proxy itself lives below the map.
const Cab := preload("res://game/vehicle/cockpit.gd")
const Kit := preload("res://game/world/mesh_kit.gd")
var game
var arms := Cab.arms()
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var cycle := 0.
var walk := 0.
var grab := 0.
var torso := Node3D.new()

func setup(scene) -> void:
	game = scene
	add_child(arms)
	add_child(torso)
	arms.show()
	var st := Kit.begin()
	Kit.limb(st,Vector3(0,.77,.118),Vector3(0,1.36,.12),.185,.225,12,Color("735039"))
	Kit.limb(st,Vector3(0,.86,.106),Vector3(0,.94,.106),.205,.204,12,Color("312322"))
	Kit.box(st,Transform3D(Basis(),Vector3(0,.901,-.106)),Vector3(.095,.069,.023),Cab.BRASS)
	Cab.mesh(torso,"Coat",st)
	st = Kit.begin()
	Kit.limb(st,Vector3(0,1.38,.1),Vector3(0,1.76,.1),.105,.154,10,Cab.INK)
	Cab.mesh(torso,"Shadow",st).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for s in [-1.,1.]:
		st = Kit.begin()
		Kit.limb(st,Vector3.ZERO,Vector3.FORWARD,.118,.09,10,Color("3c4345"))
		Kit.limb(st,Vector3.FORWARD*.72,Vector3.FORWARD*.95,.099,.1,10,Color("51483c"))
		thighs.append(Cab.mesh(self,"Trouser",st))
		st = Kit.begin()
		Kit.limb(st,Vector3.ZERO,Vector3.FORWARD,.096,.067,10,Color("41494b"))
		Kit.limb(st,Vector3.FORWARD*.53,Vector3.FORWARD,.093,.078,10,Color("42261b"))
		Kit.limb(st,Vector3.FORWARD*.62,Vector3.FORWARD*.68,.094,.094,10,Color("af713a"))
		shins.append(Cab.mesh(self,"Gaiter",st))
		st = Kit.begin()
		for band in [[.005,.037,"231d1b"],[.037,.105,"573822"]]:
			Kit.limb(st,Vector3(0,band[0],-.06),Vector3(0,band[1],-.06),.106,.101,10,Color(band[2]))
		Kit.box(st,Transform3D(Basis(),Vector3(0,.064,-.098)),Vector3(.16,.093,.245),Color("442c20"))
		for j in 4:
			Kit.beam(st,Vector3(-.052,.12,-.05-j*.029),Vector3(.052,.12,-.066-j*.029),.008,Color("c19356"))
		boots.append(Cab.mesh(self,"Boot",st))
	game.player.interacted.connect(func(id):
		if id in ["door_in","door_out","bonnet","paint","supply","coffee","share"] or id.begins_with("mile"): grab = .58)

func _process(dt: float) -> void:
	var p = game.player
	grab = maxf(0.,grab-dt)
	visible = p.mode in [p.Mode.WORLD,p.Mode.RIG] and not p.resting and p.blend<.01 and not p.exterior and game.crew.pet_time<=0. and game.director.beat!="end"
	if not visible: return
	var view: Transform3D = p.view_transform()
	var base := view.basis*Basis(Vector3.RIGHT,-p.pitch)
	var climb: float = p.rung/.68
	var eye := view.origin
	if climb>0. or p.raid_weight>0.: eye = game.camera.global_position
	if p.raid_weight>0.: base = base.slerp(Basis(Vector3.UP,game.marge.yaw),p.raid_weight)
	global_transform = Transform3D(base,eye-base.y*1.62)
	var speed := Vector2(p.velocity.x,p.velocity.z).length()
	walk = move_toward(walk,minf(speed*.45,1.),dt*6.)
	cycle += dt*minf(speed*3.7,15.)
	var gait := sin(cycle)*walk
	if climb>0.: gait = sin(climb*TAU*1.5)
	torso.position.z = .055
	position += base.z*.13*smoothstep(.49,1.26,-p.pitch)
	torso.rotation.z = gait*.034
	for i in 2:
		var s := -1. if i==0 else 1.
		var hip := Vector3(.108*s,.85,.067)
		var foot := Vector3(.124*s,maxf(0.,cos(cycle)*s)*walk*.118,-.086-s*gait*.27)
		if climb>0.: foot = Vector3(.13*s,.21+s*gait*.18,-.19)
		var knee := hip.lerp(foot,.49)+Vector3(.023*s,0,-sqrt(maxf(.001,.44*.44-hip.distance_squared_to(foot)*.25)))
		Cab.span(thighs[i],hip,knee)
		Cab.span(shins[i],knee,foot+Vector3.UP*.092)
		boots[i].position = foot
		boots[i].rotation.x = -foot.y*1.65
		var arm := arms.get_child(i)
		var shoulder := Vector3(.208*s,1.386,.087)
		var wrist := Vector3(.292*s,.82,-.096+gait*s*.23)
		if climb>0.: wrist = Vector3(.268*s,1.54-gait*s*.28,-.43)
		elif p.raid_weight>0.: wrist = wrist.lerp(Vector3(s*.265,1.12,-.46),p.raid_weight)
		elif i==1 and grab>0.: wrist = wrist.lerp(Vector3(.15,1.26,-.56),sin(PI*grab/.58))
		var elbow := shoulder.lerp(wrist,.51)+Vector3(.054*s,-.06,.132)
		arm.get_child(0).position = wrist
		arm.get_child(0).rotation = Vector3(.4,s*1.19,0)
		Cab.span(arm.get_child(1),shoulder,elbow)
		Cab.span(arm.get_child(2),elbow,wrist)
