extends Node3D
## Heat is a recoverable performance cost. The player can always limp to a stop.
const Cab := preload("res://game/vehicle/cockpit.gd")
const Kit := preload("res://game/world/mesh_kit.gd")
const Threats := preload("res://game/world/threats.gd")
var game
var m
var brake := Node3D.new()
var heat := .18
var leak := 0.
var hot := false
var hiss := 0.
var cold := 0.
var braking := false
var gauge: Label3D
var steam: CPUParticles3D
var stones: Array[Node3D] = []
var drift := Vector2.ZERO
var slide := Vector2.ZERO
var scars: Array = []
var marks: Array[Node3D] = []
var reading := -1
var clunk := 0.
var idle_camp := 0.

func setup(scene) -> void:
	game = scene
	m = scene.marge
	m.body.add_child(self)
	add_child(brake)
	brake.position = Vector3(-.197,1.92,-3.36)
	var st := Kit.begin()
	Kit.limb(st,Vector3.ZERO,Vector3(0,.07,-.25),.023,.016,9,Cab.INK)
	Kit.limb(st,Vector3(0,.07,-.25),Vector3(0,.105,-.38),.035,.03,9,Color("95422a"))
	Kit.limb(st,Vector3(0,.105,-.38),Vector3(0,.11,-.397),.022,.021,9,Cab.BRASS)
	Cab.mesh(brake,"Ratchet",st)
	gauge = Cab.legend(m.body.get_node("ServicePanel"),"",Vector3(.089,.016,.023),.023,Cab.BONE)
	steam = Threats.make_puffs(Threats.SMOKE,.58,1.85,1.3,20)
	steam.position = Vector3(.94,2.21,-4.79)
	steam.color = Color(.94,.93,.8,.54)
	steam.local_coords = false
	steam.emitting = false
	add_child(steam)
	for i in 3:
		var token := Node3D.new()
		add_child(token)
		var c: Color = [Color("ca4826"),Color("78ab91"),Color("e6b352")][i]
		st = Kit.begin()
		Kit.limb(st,Vector3.ZERO,Vector3.UP*.019,.029,.027,6,c)
		Kit.limb(st,Vector3.UP*.019,Vector3.UP*.023,.021,.021,10,Cab.INK)
		Kit.limb(st,Vector3.UP*.023,Vector3.UP*.024,.014,.014,6,c)
		Cab.mesh(token,"Road enamel",st)
		token.hide()
		stones.append(token)
	m.crashed.connect(_crash)
	game.pickers.hull_strike.connect(_hit)

func _crash(speed: float) -> void:
	if speed>6. and not m.safe:
		_hit("FRONT")

func _hit(zone: String) -> void:
	if m.safe: return
	slide += Vector2(.22 if zone=="LEFT" else -.22 if zone=="RIGHT" else 0.,-.17 if zone=="FRONT" else .17)
	var side := -1. if zone=="LEFT" else 1. if zone=="RIGHT" else (-1. if scars.size()%2 else 1.)
	if zone=="FRONT":
		leak = minf(1.,leak+.32)
		heat = minf(1.,heat+.085)
	if scars.size()>=16: return
	var n := scars.size()
	var p := Vector3(side*1.355,1.89+fposmod(.227*n,.39),-.85+fposmod(1.76*n,7.2))
	if zone=="FRONT":
		p = Vector3(side*(.83+.174*sin(n*2.)),2.52+.113*cos(n*3.),-4.466)
		p.z += (p.y-2.78)*.172
	elif zone=="REAR":
		p = Vector3(.97*side,2.04+fposmod(n*.43,1.17),6.95)
	scars.append([zone,p])
	_mark(zone,p)

func _mark(zone: String,p: Vector3) -> void:
	var st := Kit.begin()
	var glass := zone=="FRONT"
	var rng := RandomNumberGenerator.new()
	rng.seed = 745+marks.size()
	if not glass:
		Kit.limb(st,Vector3.ZERO,Vector3.BACK*.013,.064,.043,8,Color("331e19"))
		Kit.limb(st,Vector3.BACK*.013,Vector3.BACK*.016,.037,.03,7,Color("120f11"))
	for j in (7 if glass else 4):
		var a := TAU*j/7.+rng.randf_range(-.24,.24)
		var start := Vector3.ZERO
		for k in 3:
			a += rng.randf_range(-.52,.52)
			var end := start+Vector3(cos(a),sin(a),0)*rng.randf_range(.016,.073)
			Kit.beam(st,start,end,.0023 if glass else .007,Color("b4c4b8") if glass else Color("a97441"))
			start = end
	var mark := Cab.mesh(self,"Impact",st,glass)
	mark.position = p
	mark.rotation = Vector3(.17 if glass else 0.,0. if glass or zone=="REAR" else PI*.5*signf(p.x),0.)
	marks.append(mark)

func restore() -> void:
	for node in marks: node.queue_free()
	marks.clear()
	for entry in scars: _mark(entry[0],entry[1])

func flush() -> void:
	leak = 0.
	heat = .22
	hot = false
	m.heat_limit = 1.

func restart() -> void:
	if idle_camp<6. or m.snow_cover<.35: return
	cold = 1.65 if m.charge<25. else .92
	game.sound.attached(m.body,Vector3(.5,1.7,-4.),"start",-12.,.57)
	game.hud.hint("Cold block   /   Starter turning",cold)

func _physics_process(dt: float) -> void:
	if game.director.beat in ["intro","end"]: return
	idle_camp = idle_camp+dt if m.camping else 0.
	if cold>0.:
		cold = maxf(0.,cold-dt)
		if cold==0.: game.sound.cue("start")
	var load_factor := clampf(m.power,0.,1.)
	var wear: float = (100.-m.hull)*.01
	var goal: float = .24+load_factor*.39+wear*.23+leak*.63+.14*m.loose-.23*m.snow_cover
	if m.camping or absf(m.speed)<.6: goal = .11
	heat = move_toward(heat,clampf(goal,.09,1.),dt*(.075 if goal<heat else .024))
	if heat>.87 and not hot:
		hot = true
		game.hud.hint("Running hot   /   Ease off or service the front hatch",5.)
	if heat<.63: hot = false
	m.heat_limit = .16 if cold>0. else .73 if hot else 1.
	if steam.emitting!=hot: steam.emitting = hot
	hiss -= dt
	if heat>.72 and hiss<=0.:
		hiss = 1.9 if hot else 3.1
		game.sound.attached(m.body,Vector3(.6,1.7,-4.2),"air",-18. if hot else -24.,.69)
	var temp := roundi(55.+heat*58.)*(-1 if hot else 1)
	if temp!=reading:
		reading = temp
		gauge.text = ("HOT " if hot else "")+str(absi(temp))+"°C"
		gauge.modulate = Color("ff6637") if hot else Cab.BONE
	if m.handbrake!=braking:
		braking = m.handbrake
		if m.driver=="player" and not m.camping:
			game.driver_life.reach("brake",.52)
			game.sound.attached(m.body,brake.position,"bolt",-16.,1.26 if braking else .84)
	brake.rotation.x = move_toward(brake.rotation.x,.76 if braking else 0.,dt*4.)
	var thrust := Vector2(m._yaw_rate*m.speed*.005,m.seat_offset.z*.64)
	slide += ((thrust-drift)*44.-slide*6.)*dt
	drift = (drift+slide*dt).limit_length(.041)
	for i in 3:
		stones[i].visible = game.ways.found.has("mile%d"%i)
		stones[i].position = Vector3(.32+.081*i+drift.x,2.405,-4.096+drift.y)
	var vertical := 0.
	for i in m.wheels.size():
		var w: Node3D = m.wheels[i]
		vertical = maxf(vertical,absf(m.compression[i]))
		if i==0 and m.broken.has("tyre"): continue
		var squash := clampf(m.compression[i]*.32+absf(m._roll)*.12,0.,.045)
		w.scale = Vector3(1.+squash,1.-squash*.44,1.-squash*.44)
	clunk = maxf(0.,clunk-dt)
	if vertical>.065 and clunk<=0. and absf(m.speed)>4.:
		clunk = .48
		game.sound.attached(m.body,Vector3(.7,.9,-2.8),"impact_wood_heavy_001",-21.,.58+.24*m.snow_cover)
