extends RefCounted
## A supported bay can bridge one missing column. Larger openings lose
## their lintels and roof. All collision owners leave with their section.
var game
var stops:Array[Node3D] = []
var lost:Array[Vector2i] = []
var links := {}
var cells := {}
var last_contact := Vector3.ZERO

func setup(scene) -> void:
	game = scene
	for root in scene.get_children():
		for site in root.get_children():
			if site.has_meta("structure"): register(site)
	game.marge.collision_at.connect(func(p:Vector3): last_contact = p)
	game.marge.crashed.connect(func(speed:float):
		if speed>3.5: strike(last_contact,game.marge.forward()*signf(game.marge.speed)*speed,speed*speed*1700.))

func register(site:Node3D) -> void:
	stops.append(site)
	cells[site] = {}
	for part in site.get_children():
		if not part is MeshInstance3D: continue
		var cell:Vector3i = part.get_meta("cell")
		cells[site][cell] = part
		var box:AABB = part.get_aabb()
		var body := StaticBody3D.new()
		body.collision_layer = 1|game.impacts.SCENERY
		body.collision_mask = 1|game.impacts.LOOSE
		body.set_meta("bay",part)
		site.add_child(body)
		game.impacts._box(body,box.size,box.get_center())
		var marker := Vector3.ZERO
		if cell.y==0 and box.end.y>.43:
			var pos := site.to_global(box.get_center())
			marker = Vector3(pos.x,pos.z,clampf(maxf(box.size.x,box.size.z)*.47,.19,1.24))
			game.solids.add(marker)
		links[part] = [body,marker,Vector2i(stops.size()-1,part.get_index())]
	for label in site.get_children():
		if label is Label3D:
			var holder := nearest(site,label.global_position)
			if holder: label.reparent(holder,true)

func nearest(site:Node3D,at:Vector3,reach:=INF) -> MeshInstance3D:
	var point := site.to_local(at)
	var result:MeshInstance3D
	for part:MeshInstance3D in cells[site].values():
		var box := part.get_aabb()
		var d := point.distance_to(point.clamp(box.position,box.end))
		if d<reach:
			reach = d
			result = part
	return result

func shoot(a:Vector3,b:Vector3) -> bool:
	var target:MeshInstance3D
	var hit := b
	var dist := INF
	for site in stops:
		if absf(site.global_position.z-a.z)>10.+a.distance_to(b): continue
		var p := site.to_local(a)
		var q := site.to_local(b)
		for part:MeshInstance3D in cells[site].values():
			var x = part.get_aabb().intersects_segment(p,q)
			if x==null or p.distance_squared_to(x)>=dist: continue
			dist = p.distance_squared_to(x)
			target = part
			hit = site.to_global(x)
	if not target: return false
	break_bay(target,hit,(b-a).normalized()*9.,3900.)
	return true

func strike(at:Vector3,v:Vector3,energy:float) -> void:
	for site in stops:
		if at.distance_squared_to(site.global_position)>110.: continue
		var target := nearest(site,at,1.25)
		if target:
			break_bay(target,at,v,energy)
			return

func break_bay(part:MeshInstance3D,at:Vector3,v:Vector3,energy:float) -> void:
	if not is_instance_valid(part) or not links.has(part) or energy<820.: return
	var site := part.get_parent_node_3d()
	var map:Dictionary = cells[site]
	var point := site.to_local(at)
	var radius := clampf(sqrt(energy)*.004,.14,3.6)
	for section:MeshInstance3D in map.values():
		var box := section.get_aabb()
		if section==part or point.distance_to(box.get_center())<radius:
			remove(section,at,v.limit_length(17.)*.54)
	# Evaluate from the foundation upwards. Don't let two floating bays
	# become each other's support after both columns are lost.
	for level in range(1,6):
		for key:Vector3i in map.keys():
			if key.y!=level or map.has(key-Vector3i.UP): continue
			var supported := false
			for side in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
				if map.has(key+side) and map.has(key+side-Vector3i.UP) and (site.get_meta("structure")!="water_tower" or level>2):
					supported = true
					break
			if not supported: remove(map[key],at,Vector3.DOWN*.5)
	game.sound.world_cue("impact_wood_heavy_001",at,-3.,.54,28.)

func remove(part:MeshInstance3D,at:Vector3,v:Vector3,restore:=false) -> void:
	var site := part.get_parent_node_3d()
	if site==game.inspection.booth and game.inspection.flight<0.: game.inspection.flight = 8. if restore else 0.
	var entry:Array = links[part]
	lost.append(entry[2])
	cells[site].erase(part.get_meta("cell"))
	links.erase(part)
	var shell:StaticBody3D = entry[0]
	shell.collision_layer = 0
	shell.collision_mask = 0
	shell.queue_free()
	if entry[1]!=Vector3.ZERO: game.solids.remove(entry[1])
	if restore:
		part.queue_free()
		return
	var fragment:RigidBody3D = game.impacts.board(part,v,at,"Masonry")
	fragment.mass = clampf(part.get_aabb().get_volume()*114.,44.,420.)
	fragment.angular_velocity = fragment.angular_velocity.limit_length(4.5)

func restore_damage(records:Array) -> void:
	for part in links.keys():
		if links[part][2] in records: remove(part,Vector3.ZERO,Vector3.ZERO,true)
