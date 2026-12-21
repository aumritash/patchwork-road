extends Node3D
## One fixed roadside encounter. Only the torso bends, with feet planted in the snow.
const Seam := preload("res://game/world/seam.gd")
const Ground := preload("res://game/demo/ground.gd")
const Route := preload("res://game/world/route.gd")
const Kit := preload("res://game/world/mesh_kit.gd")
const Cab := preload("res://game/vehicle/cockpit.gd")
const Threats := preload("res://game/world/threats.gd")
var game
var m
var figure: Node3D
var pivot := Node3D.new()
var bend := .23
var distance := 0.
var stride := 0
var previous := Vector3.ZERO
var knocks := 0
var delay := 0.
var hush := 0.
var called := false
var close := false
var anchor := Vector3.ZERO
var first := true
var seam_lamps: MeshInstance3D

func setup(scene) -> void:
	game = scene
	m = scene.marge
	var z := Seam.boundary()-335.
	anchor = Route.point(z)+Route.right(z)*4.94
	anchor.y = Ground.height(anchor.x,anchor.z)
	figure = Threats.stilt_node(Vector3.ZERO,Vector3.FORWARD,.73)
	figure.position = anchor
	figure.basis = Basis.looking_at(-Route.right(z)*4.-Route.forward(z)*.85)
	add_child(figure)
	figure.add_child(pivot)
	pivot.position = Vector3.UP*5.11
	var upper: Node3D = figure.get_node("Skeleton").get_child(0)
	var eyes: Node3D = figure.get_child(1)
	upper.reparent(pivot,true)
	eyes.reparent(pivot,true)
	figure.hide()
	# The last telephone line crosses the seam. Paper streamers become ice teeth.
	var lit := Kit.begin()
	var st := Kit.begin()
	var at := Seam.boundary()
	for sign_x in [-1.,1.]:
		for j in 8:
			var cz := at+31.-j*8.5
			var a: Vector3 = Route.point(cz)+Route.right(cz)*sign_x*7.98
			a.y = Ground.height(a.x,a.z)
			var tip: Vector3 = a+Vector3(sign_x*.19,4.4+sin(j*.4),0)
			var snow := cz<at
			var c := Color("283648") if snow else Color("8e4325")
			Kit.beam(st,a-Vector3.UP*.5,tip,.131,c)
			var cross := Route.right(cz)*1.08
			Kit.beam(st,tip-cross,tip+cross,.077,c)
			for k in 6:
				var root: Vector3 = tip+cross*(k*.34-.84)
				var tail: Vector3 = root+Vector3(0,-.36-.4*absf(sin(k*13.+j)),.07 if snow else .44)
				Kit.limb(st,root,tail,.106,.008 if snow else .074,4,Color("92bfd1") if snow else Color("d87b37"))
			Kit.limb(lit,tip,tip+Vector3.UP*.36,.086,.08,6,Color("ffd36f") if not snow else Color("79cedb"))
	Cab.mesh(self,"Last wire",st)
	seam_lamps = Cab.mesh(self,"Way lights",lit,true)

func _step() -> void:
	var side := -1. if stride%2 else 1.
	var at: Vector3 = m.position+m.right()*(-3.45+side*.37)+m.forward()*8.
	game.night._print_foot(at,m.yaw,.91)
	game.sound.world_cue("step",at,-13.,.62,10.)
	stride += 1
	if stride==3:
		game.keepsakes.listening = 5.
		game.keepsakes.startled_side = -1.
		game.sound.growl()

func _physics_process(dt: float) -> void:
	var d = game.director
	var past: float = Seam.boundary()-m.position.z
	seam_lamps.visible = absf(past)<260.
	hush = maxf(0.,hush-dt)
	if d.beat not in ["frostwood","to_end"] or d._failing:
		figure.hide()
		previous = m.position
		return
	if past>88. and past<167. and stride<19:
		distance += minf(previous.distance_to(m.position),1.)
		if distance>5.5:
			distance -= 5.5
			_step()
	previous = m.position
	if past>215. and past<241. and stride>=3 and not called and not game.hud.talking() and not game.player.frozen:
		called = true
		game.hud.caption("DOT","Left mirror. Those tracks stop when we do.")
	if past>238. and past<320. and knocks<5:
		delay -= dt
		if delay<=0.:
			delay = [.88,.71,.59,.48,1.][knocks]
			var pt := Vector3(.58 if knocks%2 else -.58,4.19,5.2-knocks*1.51)
			game.sound.attached(m.body,pt,"impact_wood_heavy_001",-12.,.63)
			game.sound.attached(m.body,pt,"footstep_wood_003",-15.,.71)
			game.keepsakes.listening = 3.
			game.keepsakes.startled_side = signf(pt.x)
			if knocks==0: hush = 4.75
			knocks += 1
	var gap: float = m.position.z-anchor.z
	figure.visible = gap<168. and gap> -128.
	if not figure.visible: return
	var light: bool = m.lights_on and not m.brownout and gap<53. and gap> -41.
	if not light and gap<66. and gap> -11.:
		bend = move_toward(bend,1.,dt*.84)
	pivot.rotation.x = -lerpf(.14,1.93,smoothstep(0.,1.,bend))
	if gap<41. and gap>0. and not close:
		close = true
		hush = 4.6
		game.keepsakes.listening = 4.8
		game.keepsakes.startled_side = 1.
		game.sound.world_cue("scritch",anchor+Vector3.UP*4.,-8.,.39,25.)
	if gap<14. and gap>0. and first:
		first = false
		game.sound.world_cue("pressure",anchor+Vector3.UP*3.3,-10.,.48,18.)
		if not light: game.player.shake(.11)
