extends Node3D
## Controls attached to the cab. All targets here are in body coordinates.
const Cab := preload("res://game/vehicle/cockpit.gd")
const Kit := preload("res://game/world/mesh_kit.gd")
const KEYHOLE := Vector3(-.262,2.256,-3.89)
const LEVER := Vector3(-.05,2.135,-3.52)
var game
var truck
var key := Node3D.new()
var stick := Node3D.new()
var miles: Label3D
var trip := Node3D.new()
var handle := Node3D.new()
var feet: Array[Node3D] = []
var side_views: Array[SubViewport] = []
var mirrors: Array[MeshInstance3D] = []
var action := ""
var elapsed := 0.
var duration := 0.
var last_gear := 0
var idle := 0.
var gripper := Node3D.new()
var reload_arm := Node3D.new()
var watch := Node3D.new()
var photo := Node3D.new()
var minute := Node3D.new()
var hour := Node3D.new()
var last_distance := -1
var taught_wipe := false

func setup(scene) -> void:
	game = scene
	truck = game.marge
	add_child(key)
	key.position = KEYHOLE
	var st := Kit.begin()
	Kit.limb(st,KEYHOLE+Vector3.FORWARD*.16,KEYHOLE,.038,.035,12,Cab.INK)
	Kit.limb(st,KEYHOLE,KEYHOLE+Vector3.BACK*.006,.031,.031,16,Cab.BRASS)
	Cab.mesh(self,"Ignition",st)
	st = Kit.begin()
	Kit.limb(st,Vector3.ZERO,Vector3.BACK*.052,.009,.009,6,Cab.BRASS)
	Kit.box(st,Transform3D(Basis(),Vector3(0,0,.055)),Vector3(.054,.023,.019),Color("cb542c"))
	Cab.mesh(key,"Key",st)
	add_child(stick)
	stick.position = Vector3(0,1.72,-3.6)
	st = Kit.begin()
	var knob := LEVER-stick.position
	Kit.limb(st,Vector3.ZERO,knob,.025,.014,10,Cab.BRASS)
	Kit.limb(st,knob-Vector3.UP*.044,knob+Vector3.UP*.023,.04,.055,12,Color("653629"))
	Kit.limb(st,knob+Vector3.UP*.023,knob+Vector3.UP*.032,.055,.042,12,Cab.BONE)
	Cab.mesh(stick,"Shifter",st)
	truck.body.get_node("ServicePanel").add_child(trip)
	miles = Cab.legend(trip,"000.00",Vector3(-.089,.016,.023),.023,Cab.BONE)
	for i in 2:
		_side_view(i)
		_boot(i)
	_watch()
	_portrait()
	truck.turret.add_child(gripper)
	Cab.grip(gripper,1.)
	truck.turret.get_node("TurretMesh").add_child(handle)
	st = Kit.begin()
	Kit.limb(st,Vector3(.025,0,0),Vector3(.194,0,0),.02,.02,9,Cab.BRASS)
	Kit.limb(st,Vector3(.194,-.073,0),Vector3(.194,.073,0),.023,.023,9,Cab.INK)
	Cab.mesh(handle,"Pull",st)
	handle.position = Vector3(0,.84,-.81)
	gripper.add_child(reload_arm)
	st = Kit.begin()
	Kit.limb(st,Vector3.ZERO,Vector3.FORWARD,.064,.045,9,Color("80573a"))
	Cab.mesh(reload_arm,"Canvas",st)
	gripper.hide()
	game.pickers.hull_strike.connect(func(_zone): reach("brace",.46))
	game.player.interacted.connect(func(id):
		if id=="leave_seat": action = "")


func _side_view(i: int) -> void:
	var sign_x := -1. if i==0 else 1.
	var feed := SubViewport.new()
	feed.size = Vector2i(128,224)
	feed.render_target_update_mode = SubViewport.UPDATE_DISABLED
	feed.positional_shadow_atlas_size = 0
	add_child(feed)
	var eye := Camera3D.new()
	eye.set_cull_mask_value(2,false)
	eye.set_cull_mask_value(4,false)
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.fov = 84.
	eye.far = 128.
	feed.add_child(eye)
	eye.make_current()
	var pane := MeshInstance3D.new()
	var face := QuadMesh.new()
	face.size = Vector2(.157,.405)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = feed.get_texture()
	mat.uv1_scale = Vector3(-1,1,1)
	mat.uv1_offset = Vector3(1,0,0)
	face.material = mat
	pane.mesh = face
	pane.layers = 8
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.position = Vector3(sign_x*1.635,2.7,-4.36)
	add_child(pane)
	game.rear.set_cull_mask_value(4,false)
	mirrors.append(pane)
	side_views.append(feed)


func _boot(i: int) -> void:
	var foot := Node3D.new()
	add_child(foot)
	feet.append(foot)
	var st := Kit.begin()
	Kit.limb(st,Vector3.ZERO,Vector3(0,.12,-.205),.069,.057,10,Color("543226"))
	Kit.box(st,Transform3D(Basis(Vector3.RIGHT,.54),Vector3(0,.022,-.124)),Vector3(.136,.036,.27),Color("272121"))
	for j in 4:
		var p := Vector3(-.05,.085+.01*j,-.05-.022*j)
		Kit.beam(st,p,p+Vector3(.1,.012,-.018),.009,Cab.BRASS)
	Cab.mesh(foot,"Boot",st)
	st = Kit.begin()
	var x := -.72 if i==0 else -.38
	foot.position = Vector3(x,1.432,-3.735)
	var knee := Vector3(x,1.975,-3.626)
	Kit.limb(st,Vector3(x,1.99,-3.22),knee,.115,.089,10,Color("3a4250"))
	Kit.limb(st,knee,foot.position+Vector3.UP*.035,.098,.072,10,Color("353e4a"))
	Cab.mesh(self,"Trouser",st).name = "Leg%d"%i


func _watch() -> void:
	truck.hands.get_child(0).get_child(0).add_child(watch)
	watch.position = Vector3(-.006,-.065,.113)
	var st := Kit.begin()
	Kit.limb(st,Vector3.ZERO,Vector3.BACK*.01,.028,.026,20,Cab.BRASS)
	Kit.limb(st,Vector3.BACK*.01,Vector3.BACK*.012,.022,.022,20,Cab.INK)
	for i in 12:
		var ray := Vector3.UP.rotated(Vector3.BACK,i*PI/6.)
		Kit.beam(st,ray*.018+Vector3.BACK*.013,ray*.021+Vector3.BACK*.013,.0016,Cab.BONE)
	Cab.mesh(watch,"Watch",st,true)
	for hand in [minute,hour]:
		watch.add_child(hand)
		hand.position.z = .014
		st = Kit.begin()
		Kit.beam(st,Vector3.ZERO,Vector3.UP*(.017 if hand==minute else .011),.002,Cab.BONE)
		Cab.mesh(hand,"Hand",st,true)


func _portrait() -> void:
	# June's in-game painted portrait, tucked under the visor.
	add_child(photo)
	photo.position = Vector3(-.34,3.251,-4.032)
	photo.rotation.z = -.12
	game.keepsakes._box(photo,Vector3.ZERO,Vector3(.13,.161,.008),Cab.BONE)
	var tile := AtlasTexture.new()
	tile.atlas = game.hud.FACES
	var cell := tile.atlas.get_size()/4.
	tile.region = Rect2(Vector2(3,0)*cell+Vector2.ONE*6.,cell-Vector2.ONE*12.)
	var print_face := Sprite3D.new()
	print_face.texture = tile
	print_face.pixel_size = .116/tile.get_width()
	print_face.position = Vector3(0,.013,.007)
	print_face.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	photo.add_child(print_face)
	Cab.legend(photo,"JUNE",Vector3(0,-.061,.007),.016,Cab.INK)


func reach(id: String, seconds: float) -> void:
	if action!="" and elapsed<duration and id in ["shift","rest","warm"]: return
	action = id
	duration = seconds
	elapsed = 0.


func _process(dt: float) -> void:
	var seated: bool = game.player.mode==game.player.Mode.SEAT and not game.player.exterior and not (game.director.cold_start and game.director.beat=="intro")
	var xf: Transform3D = truck.body.get_global_transform_interpolated()
	for i in 2:
		var mirror := mirrors[i]
		mirror.visible = seated and not truck.broken.has("mirror%d"%i)
		if not mirror.visible or not game.camera.is_position_in_frustum(mirror.global_position): continue
		var feed := side_views[i]
		if (Engine.get_process_frames()+i)%[5,3,2][game.hud.menu.quality]!=0: continue
		var side := -1. if i==0 else 1.
		var eye := feed.get_child(0) as Camera3D
		var view := Basis.looking_at(Vector3(side*.215,-.16,1.))
		eye.global_transform = (xf*Transform3D(view,Vector3(side*1.68,2.71,-4.26))).orthonormalized()
		feed.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in 2:
		feet[i].visible = seated
		get_node("Leg%d"%i).visible = seated
	feet[1].rotation.x = -.23*maxf(0.,truck.throttle)
	feet[0].position.x = move_toward(feet[0].position.x,-.55 if truck.throttle<0. else -.72,dt*1.55)
	feet[0].rotation.x = -.19*maxf(0.,-truck.throttle)
	if not taught_wipe and seated and game.director.beat=="route" and game.run.distance>130. and game.hud._hint_left<=0.:
		taught_wipe = true
		game.hud.hint("A  Wipers     LB  Mirror     Stop and press D-pad down to camp" if game.hud.pad else "V  Wipers     M  Mirror     Stop and press K to camp",6.)
	var dist := floori(game.run.distance/10.)
	if dist!=last_distance:
		last_distance = dist
		miles.text = "%06.2f"%(dist*.01)
	minute.rotation.z = -game.run.elapsed*TAU/3600.
	hour.rotation.z = -2.1+minute.rotation.z/12.
	if last_gear!=truck.gear:
		last_gear = truck.gear
		reach("shift",.54)
	if seated and Input.is_action_just_pressed("lights"): reach("light",.55)
	if seated and Input.is_action_just_pressed("horn"): reach("horn",.38)
	var moving: bool = absf(truck.speed)>1.
	idle = idle+dt if seated and absf(truck.steer)<.07 and game.director.beat in ["route","pre_chase","frostwood","to_end"] else 0.
	if idle>10.:
		if not moving and truck.snow_cover>.7: reach("warm",2.3)
		elif moving and absf(truck.speed)<9.: reach("rest",1.65)
		idle = 0.
	if action in ["rest","warm"] and (absf(truck.steer)>.1 or (action=="warm" and moving)): elapsed = maxf(elapsed,duration*.79)
	elapsed = minf(duration,elapsed+dt)
	var phase := elapsed/maxf(duration,.001)
	var weight := smoothstep(0.,.31,phase)*(1.-smoothstep(.71,1.,phase))
	if action!="shift" or phase>=.28:
		stick.rotation.x = move_toward(stick.rotation.x,.24 if truck.gear%2 else -.17,dt*3.)
		stick.rotation.z = move_toward(stick.rotation.z,-.115 if truck.gear>=2 else .06,dt*2.)
	key.rotation.z = -.9*weight if action=="key" else 0.
	if not seated or phase>=1.: action = ""
	truck.hands.visible = seated
	if seated:
		Cab.pose(truck.hands,action,weight,phase,stick.transform*(LEVER-stick.position))
	var cooldown: float = game.gun._cooldown
	var progress: float = 1.-cooldown/game.gun.reload_time()
	gripper.visible = game.player.mode==game.player.Mode.TURRET and cooldown>0.
	handle.position.z = -.81+.65*sin(clampf(progress,0.,1.)*PI)
	if gripper.visible:
		var p: Vector3 = truck.turret.get_node("TurretMesh").transform*(handle.position+Vector3.RIGHT*.194)
		gripper.get_child(0).transform = Transform3D(Basis(Vector3.UP,.35),p)
		Cab.span(reload_arm,Vector3(.35,1.23+game.player._lift(),.52),p+Vector3(0,-.05,.06))
