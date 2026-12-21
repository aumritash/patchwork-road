extends Node3D
## Night coming down over Frostwood, and the Stilts that walk in it.
##
## The light follows the road, not a clock: it's afternoon in Sunbleach, and
## the further Marge drives into Frostwood the darker it gets (`night`, 0 to 1).
##
## The Stilts freeze in light (docs/lore/patches.md). With Marge's lights on,
## any Stilt near her, or in her headlights, stops dead. With them off after
## dark, the ones near the road walk in, a long stride at a time, and the one
## that reaches her hits her. Hence the Hauler's Code, rule 9: lights on after dark.

signal footfall(at: Vector3)
signal strike_at(at: Vector3)
signal struck(damage: float)
signal stilt_moving(distance: float)

const Stilt := preload("res://game/characters/stilt.gd")
const Threats := preload("res://game/world/threats.gd")
const Seam := preload("res://game/world/seam.gd")
const Route := preload("res://game/world/route.gd")
const Ground := preload("res://game/demo/ground.gd")
const MargeScript := preload("res://game/demo/marge.gd")

const DAY_SKY_TOP := Color(0.38, 0.44, 0.58)
const DAY_SKY_HOR := Color(0.78, 0.82, 0.89)
const DAY_PAPER := Color(0.86, 0.89, 0.95)
const NIGHT_SKY_TOP := Color("080d24")
const NIGHT_SKY_HOR := Color("192747")
const NIGHT_PAPER := Color("243151")
## Night falls over this stretch of road past the Seam (metres).
const DUSK_FROM := 0.0
const DUSK_TO := 145.0
const CROSSING := Threats.FIRST_CROSSING
const REVEAL := 110.
const LESSON_TIME := 11.0
var lesson_left := LESSON_TIME
const STRIDE := 5.0
const STRIDE_TIME := 0.9
const REACH := 9.0
const WANDER := 42.0
const LIT_NEAR := 42.0
const LIT_CONE := 70.0

var marge: MargeScript
var sun: DirectionalLight3D
var env: Environment
var post: ShaderMaterial
var night := 0.0
var stilts: Array[Dictionary] = []
var frozen_count := 0
const Kit := preload("res://game/world/mesh_kit.gd")
const TRACK_LIMIT := 48
var tracks := MultiMesh.new()
var footprints := 0
var _roof_light: OmniLight3D


func _ready() -> void:
	_prepare_tracks()
	var spots := Threats.stilt_positions()
	for i in spots.size():
		var p := spots[i]
		var size: float = Threats.STILT_SPOTS[i][3]
		# Built at the origin facing -Z, so the node can walk it about.
		var node := Threats.stilt_node(Vector3.ZERO, Vector3.FORWARD, size)
		node.name = "Stilt%d" % i
		node.hide()
		add_child(node)
		stilts.append({"node": node, "home": p, "pos": p, "from": p, "to": p, "t": 1.0, "wait": randf_range(0.0, 1.0), "cool": 0.0, "lit": false})


func setup(m: MargeScript) -> void:
	marge = m
	# Marge's light bar and work lights, so the ground around her is lit too.
	_roof_light = OmniLight3D.new()
	_roof_light.position = Vector3(0.0, 4.6, -1.0)
	_roof_light.light_color = Color("ffe2a8")
	_roof_light.light_energy = 2.2
	_roof_light.omni_range = 22.0
	_roof_light.visible = false
	marge.body.add_child(_roof_light)


func encounter_active() -> bool:
	return marge!=null and Seam.boundary()-marge.position.z>=REVEAL

func _physics_process(delta: float) -> void:
	if marge == null:
		return
	var past := Seam.d(marge.position.x, marge.position.z)
	night = smoothstep(DUSK_FROM, DUSK_TO, past)
	post.set_shader_parameter("dusk", night)
	post.set_shader_parameter("lamps", 1.0 if marge.lights_on and not marge.brownout else 0.0)
	_light()
	_roof_light.visible = marge.lights_on and not marge.brownout and night > 0.2
	if past < 0.:
		lesson_left = LESSON_TIME
	elif encounter_active():
		lesson_left = maxf(0.,lesson_left-delta)
	frozen_count = 0
	for s in stilts:
		var present := encounter_active() and (s==stilts[0] or Seam.boundary()-marge.position.z>155.)
		s.node.visible = present
		if not present:
			s.lit = false
			s.windup = 0.
			continue
		_step(s, delta)
		if s.lit:
			frozen_count += 1


func _light() -> void:
	sun.light_energy = lerpf(1.1, 0.1, night)
	sun.light_color = Color("ffcf95").lerp(Color("9fb0ff"), night)
	env.ambient_light_energy = lerpf(0.89, 0.29, night)
	env.ambient_light_color = Color("a2acae").lerp(Color("4b5a92"), night)
	post.set_shader_parameter("sky_top_b", DAY_SKY_TOP.lerp(NIGHT_SKY_TOP, night))
	post.set_shader_parameter("sky_hor_b", DAY_SKY_HOR.lerp(NIGHT_SKY_HOR, night))
	post.set_shader_parameter("paper_b", DAY_PAPER.lerp(NIGHT_PAPER, night))


func _step(s: Dictionary, delta: float) -> void:
	var node: Node3D = s["node"]
	var pos: Vector3 = s["pos"]
	var to_marge := marge.position - pos
	to_marge.y = 0.0
	var dist := to_marge.length()
	s["cool"] = maxf(float(s["cool"]) - delta, 0.0)
	var lit := false
	if marge.lights_on and not marge.brownout:
		var ahead := -to_marge.normalized().dot(marge.forward())
		var wide := marge.powered_floods()
		var dim := not wide and (marge.broken.has("lamp0") if to_marge.dot(marge.right())>0. else marge.broken.has("lamp1"))
		lit = dist < LIT_NEAR or (ahead > cos(deg_to_rad(44. if wide else 32.)) and dist < (92. if wide else 53. if dim else LIT_CONE))
	s["lit"] = lit
	# Freeze cancels the wind-up. A short fuse flicker can release a foot
	# but cannot land a blow before the driver has time to react.
	var close_enough: bool = lesson_left<=0. and dist<REACH and not lit and night>.45 and s.cool<=0.
	s["windup"] = float(s.get("windup",0.))+delta if close_enough else 0.
	# Establish the spawn pose even if the first frame is already lit.
	if lit and s.has("posed"):
		return
	s["posed"] = true
	var crossing := node.name=="Stilt0" and marge.position.z>pos.z-7. and dist<84. and int(s.get("steps",0))<4
	if crossing and not lit and s.t>=1.:
		s["steps"] = int(s.get("steps",0))+1
		s["from"] = pos
		s["to"] = pos+Route.right(Seam.boundary()-CROSSING)*4.35
		s["t"] = 0.
	var t: float = s["t"]
	var before := t
	if t < 1.0:
		# Mid-stride. Light stops it dead, wherever its foot is.
		if not lit:
			t = minf(t + delta / (1.36 if node.name=="Stilt0" and s.has("steps") else STRIDE_TIME*.55), 1.0)
			s["t"] = t
			pos = Vector3(s["from"]).lerp(Vector3(s["to"]), smoothstep(0.0, 1.0, t))
			pos.y = Ground.height(pos.x, pos.z) - 0.2 + sin(t * PI) * .24
	elif lesson_left<=0. and night > 0.45 and dist < 80.0 and not lit and (node.name != "Stilt3" or dist < 31.0):
		s["wait"] = float(s["wait"]) - delta
		if float(s["wait"]) <= 0.0:
			s["wait"] = STRIDE_TIME * 0.45
			var home: Vector3 = s["home"]
			# Intercept a moving truck in darkness, without changing a frozen pose.
			var aim := to_marge
			if dist>REACH*1.8 and not marge.lights_on:
				aim += marge.forward()*clampf(marge.speed*.75,-4.,11.)
			var next := pos + aim.normalized() * minf(STRIDE, maxf(dist - (REACH - 1.5), 0.0))
			if next.distance_squared_to(pos) > .001 and Vector2(next.x - home.x, next.z - home.z).length() <= WANDER:
				s["from"] = pos
				s["to"] = next
				s["t"] = 0.0
				stilt_moving.emit(dist)
	s["pos"] = pos
	if s.windup>=1.15:
		s["cool"] = 7.0
		marge.damage(12.0)
		strike_at.emit(pos + Vector3.UP*2.5)
		struck.emit(12.0)
		# It lurches back after the blow.
		s["from"] = pos
		s["to"] = pos - to_marge.normalized() * 6.0
		s["t"] = 0.0
	var look := to_marge if dist > 0.5 else Vector3.FORWARD
	var phase := float(s["t"])
	var lean := .045*sin(PI*phase)
	node.global_transform = Transform3D(Basis.looking_at(look.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, -lean), pos)
	var legs := node.get_node("Skeleton") as Stilt
	# Each foot spends half the move planted. The other arcs over the ground.
	for i in 2:
		var swing := clampf(phase*2.-i,0.,1.)
		var step_center := Vector3(s["from"]).lerp(Vector3(s["to"]),smoothstep(0.,1.,swing))
		var lateral := Vector3(-.74 if i==0 else .74,0,-.28)
		var foot := step_center + node.global_basis * (lateral*legs.scale.x)
		foot.y = Ground.height(foot.x,foot.z)-.06+.93*sin(PI*swing)
		legs.plant(i,legs.to_local(foot))
		if before*2.<i+1 and phase*2.>=i+1 and not lit:
			_print_foot(foot,node.rotation.y,legs.scale.x)
			footfall.emit(foot)


func _prepare_tracks() -> void:
	# Twin narrow toe slits and a raised lip of broken snow.
	var st := Kit.begin()
	for side: float in [-1.,1.]:
		var toe := Vector3(.096*side,0,-.39)
		var heel := Vector3(.048*side,0,.22)
		Kit.limb(st,heel,toe,.066,.014,6,Color("26354b"))
		Kit.limb(st,heel+Vector3(.072*side,-.01,0),toe+Vector3(.035*side,0,.02),.054,.009,6,Color("a7bbc7"))
	tracks.transform_format = MultiMesh.TRANSFORM_3D
	tracks.mesh = Kit.finish(st)
	tracks.instance_count = TRACK_LIMIT
	tracks.visible_instance_count = 0
	var marks := MultiMeshInstance3D.new()
	marks.multimesh = tracks
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marks)


func _print_foot(point: Vector3, yaw: float, size: float) -> void:
	point.y = Ground.height(point.x,point.z)+.024
	var slope_x := Ground.height(point.x-.22,point.z)-Ground.height(point.x+.22,point.z)
	var slope_z := Ground.height(point.x,point.z-.22)-Ground.height(point.x,point.z+.22)
	var up := Vector3(slope_x,.44,slope_z).normalized()
	var frame := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,yaw)
	tracks.set_instance_transform(footprints%TRACK_LIMIT,Transform3D(frame.scaled(Vector3(size,.54,size)),point))
	footprints += 1
	tracks.visible_instance_count = mini(footprints,TRACK_LIMIT)
