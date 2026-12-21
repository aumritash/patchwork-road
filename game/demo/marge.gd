extends Node3D
## Old Marge, drivable. A heavy eight-wheeler driven by a simple bicycle model
## (no physics engine): the ground comes from the terrain's height function, and
## she runs into the world's solid circles (game/world/solids.gd). Keeping her
## off the physics engine keeps her steady and predictable, which also suits
## co-op later (plan §8.2: the server simulates her, everyone else follows).
##
## Whoever drives sets `throttle`, `steer_in` and `handbrake` every physics
## frame. `driver` says who that is: "player", "dot" (Dot steers along the road
## at `autopilot_speed`) or "none" (parked).
##
## This node is her pose on the ground. The model built by rig_builder.gd is
## its child "Model"; everything you can walk on rides its "Body", which sways
## on the suspension.

signal collision_at(at: Vector3)
signal crashed(impact: float)
signal hull_changed(hull: float)

const RigBuilder := preload("res://game/vehicle/rig_builder.gd")
const Ground := preload("res://game/demo/ground.gd")
const Route := preload("res://game/world/route.gd")
const SolidGrid := preload("res://game/demo/solid_grid.gd")

## The demo rig: the starting truck plus a roof deck and June's harpoon turret.
const MODULES := ["deck", "turret", "rear_gun"]
## Metres per authored rig unit. Keep the physics root at unit scale.
const RIG_SCALE := 1.10
const FRONT_U := 3.0 * RIG_SCALE
const REAR_U := -2.425 * RIG_SCALE
const WHEELBASE := FRONT_U - REAR_U
const TOP_SPEED := 22.0
const TOP_ROUGH := 12.0
const REVERSE_TOP := 6.0
const ENGINE := 4.22
const BRAKE := 10.0
const HANDBRAKE := 7.0
const ROLL_ROAD := 0.3
const ROLL_ROUGH := 1.1
const MAX_STEER := 0.6
const HULL_MAX := 100.0
## Circles standing in for her footprint when she hits things: [u, radius].
const FOOTPRINT := [
	Vector2(3.6, 1.25) * RIG_SCALE, Vector2(1.2, 1.35) * RIG_SCALE,
	Vector2(-1.3, 1.35) * RIG_SCALE, Vector2(-3.8, 1.35) * RIG_SCALE,
	Vector2(-5.8, 1.35) * RIG_SCALE,
]

var throttle := 0.0
var steer_in := 0.0
var blade := false
var low_range := false
var wheelspin := 0.
var heat_limit := 1.
var handbrake := false
var driver := "none"
var autopilot_speed := 13.0

var speed := 0.0
var steer := 0.0
var yaw := 0.0
var hull := HULL_MAX
var brownout := false
var broken := {}
var camping := false
var grade := 0.
var lights_on := false
var solids: SolidGrid

var model: Node3D
var body: Node3D
var steering: Node3D
var hands: Node3D
var pointers: Array[Node3D] = []
var fuel_readout: Label3D
var charge_readout: Label3D
var beam_lamp: Label3D
var hull_lamp: Label3D
var gear_lamp: Label3D
var turret: Node3D
var wheels: Array[Node3D] = []
var headlights: Array[SpotLight3D] = []

var _pitch := 0.0
var _roll := 0.0
var _sway := Vector3.ZERO
var _sway_v := Vector3.ZERO
var _prev_speed := 0.0
var _yaw_rate := 0.0
# Shared by the gearbox, seat and engine mix.
var gear := 0
var shift_left := 0.0
var seat_offset := Vector3.ZERO
var _side_speed := 0.0
var _surface_phase := 0.0
var _spin := 0.0


var guard: Node3D
var bent_guard: Node3D
var cracked_glass: Node3D
var exhaust_leak: CPUParticles3D


func _show_damage(remaining: float) -> void:
	cracked_glass.visible = remaining <= 85.0
	bent_guard.visible = remaining <= 60.0
	guard.visible = not bent_guard.visible
	exhaust_leak.emitting = remaining <= 30.0
	exhaust_leak.visible = exhaust_leak.emitting


func _fit_damage() -> void:
	guard = body.get_node("FrontGuard")
	bent_guard = preload("res://assets/models/bent_guard.glb").instantiate()
	cracked_glass = preload("res://assets/models/star_crack.glb").instantiate()
	exhaust_leak = preload("res://game/world/threats.gd").make_puffs(Color("554a40"),.41,2.3,1.28,18)
	exhaust_leak.position = Vector3(1.22,2.2,-4.12)
	exhaust_leak.local_coords = true
	exhaust_leak.gravity = Vector3(.72,.58,1.3)
	for piece in [bent_guard,cracked_glass,exhaust_leak]:
		body.add_child(piece)
	hull_changed.connect(_show_damage)
	_show_damage(hull)


func _ready() -> void:
	model = RigBuilder.build(MODULES)
	model.name = "Model"
	model.scale = Vector3.ONE * RIG_SCALE
	add_child(model)
	body = model.get_node("Body")
	_fit_damage()
	steering = body.get_node("Steering")
	hands = body.get_node("FPArms")
	fuel_readout = body.get_node("Panel/Fuel")
	charge_readout = body.get_node("Panel/Battery")
	beam_lamp = body.get_node("BeamLamp")
	hull_lamp = body.get_node("HullLamp")
	gear_lamp = body.get_node("GearLamp")
	for pointer in body.get_node("Dials").get_children():
		pointers.append(pointer)
	# The turret rides the body too, so everything you stand on sways together.
	turret = model.get_node("Turret")
	model.remove_child(turret)
	body.add_child(turret)
	turret.position = Vector3(0, RigBuilder.ROOF_V+.40,3.25)
	turret.rotation.y = PI
	for c in model.get_children():
		if c.name.begins_with("Wheel"):
			wheels.append(c)
			compression.append(0.)
			rest_height.append(c.position.y)
	for s in [-1.0, 1.0]:
		var l := SpotLight3D.new()
		l.name = "Headlight"
		l.position = Vector3(s * 0.92, 1.75, -4.7)
		l.rotation.x = deg_to_rad(-4.0)
		l.light_color = Color("fff0c8")
		l.light_energy = 10.0
		l.spot_range = 55.0
		l.spot_angle = 28.0
		l.spot_attenuation = 0.6
		l.visible = false
		body.add_child(l)
		headlights.append(l)
	_add_hull_collider()


## Put her on the road at `z`, facing the way traffic goes.
func place_on_road(z: float) -> void:
	var f := Route.forward(z)
	yaw = atan2(-f.x, -f.z)
	position = Route.point(z)
	speed = 0.0
	steer = 0.0
	steer_in = 0.0
	throttle = 0.0
	power = 0.0
	cable_drag = 0.
	gear = 0
	shift_left = 0.0
	seat_offset = Vector3.ZERO
	_side_speed = 0.0
	_pitch = 0.0
	_roll = 0.0
	_yaw_rate = 0.0
	_prev_speed = 0.0
	_sway = Vector3.ZERO
	_sway_v = Vector3.ZERO
	_settle(1.0)
	reset_physics_interpolation()


func forward() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func right() -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw))


func set_lights(on: bool) -> void:
	lights_on = on
	for l in headlights:
		l.visible = on and not brownout and not broken.has("lamp%d"%headlights.find(l))


var fuel := 100.
var charge := 100.
var armoured := false
var floods := false
var compression := PackedFloat32Array()
var rest_height := PackedFloat32Array()
var ice := 0.
var loose := 0.
var snow_cover := 0.
var grip := 1.
var slush := 0.


func powered_floods() -> bool:
	return lights_on and floods and charge>8. and not brownout


var cable_drag := 0.0
var power := 0.0
var safe := false


func take_ram(zone: String, amount: float) -> void:
	# Local impulses use the normal damped suspension and tyre grip.
	if zone in ["LEFT","RIGHT"]:
		var push := 1. if zone=="LEFT" else -1.
		_side_speed = clampf(_side_speed+push*2.7,-3.,3.)
		_sway_v.y -= push*.38
	else:
		var push := 1. if zone=="REAR" else -1.
		speed = clampf(speed+push*1.7,-REVERSE_TOP,TOP_SPEED)
		_sway_v.x += push*.31
	_sway_v.z -= .23
	damage(amount*.6 if blade and zone=="FRONT" else amount)


func damage(amount: float) -> void:
	if safe:
		return
	hull = maxf(hull - amount*(.7 if armoured else 1.), 0.0)
	hull_changed.emit(hull)


func _physics_process(delta: float) -> void:
	if camping:
		throttle = 0.
		steer_in = 0.
		handbrake = true
	match driver:
		"dot":
			_autopilot()
		"none":
			throttle = 0.0
			steer_in = 0.0
			handbrake = true
	_drive(delta)
	_collide()
	_settle(delta)
	_animate(delta)


func _drive(delta: float) -> void:
	var road := Ground.on_road(position.x, position.z)
	# Wider downshift margin keeps the transmission stable near a boundary.
	shift_left = maxf(0.,shift_left-delta)
	if shift_left <= 0.:
		var old := gear
		if speed > (gear+1)*5.2 and gear < 3:
			gear += 1
		elif speed < gear*5.2-1.2 and gear > 0:
			gear -= 1
		if gear != old:
			shift_left = .28
	var top := TOP_SPEED if road else TOP_ROUGH
	top *= heat_limit
	if broken.has("tyre"): top *= .82
	if fuel<=5.: top = minf(top,10.)
	var seam := preload("res://game/world/seam.gd").boundary()
	ice = smoothstep(32.,137.,seam-position.z) * (.59+.31*sin(position.z*.083)) if road else 0.
	# Gravel shoulders give way to soft sand, then packed snow beyond the Seam.
	var verge := absf(position.x-Route.x_at(position.z))-Route.ROAD_HALF_WIDTH
	loose = 0. if road else lerpf(.38,1.,smoothstep(.6,4.8,verge))
	snow_cover = smoothstep(1.,48.,seam-position.z)
	slush = loose*smoothstep(-36.,-6.,seam-position.z)*(1.-smoothstep(4.,54.,seam-position.z))
	grip = clampf(1.-.16*slush-.26*ice-loose*lerpf(.19,.32,snow_cover),.55,1.)
	var drift_depth := snow_cover*loose*(.62+.38*sin(position.z*.47))
	if not blade: top *= 1.-.28*drift_depth
	wheelspin = move_toward(wheelspin,loose*maxf(0.,throttle)*(1.-smoothstep(2.,10.,absf(speed)))*(.35 if low_range else 1.),delta*2.)
	var a := 0.0
	power = move_toward(power,maxf(0,throttle),delta * (2.3 if throttle>power else 6.5))
	if throttle > 0.05:
		if speed < -0.3:
			a = BRAKE * throttle
		else:
			a = ENGINE * power * (1.23 if low_range and speed<8. else 1.) * (1.-wheelspin*.24) * clampf(1.0 - speed / top, -1.0, 1.0)
	elif throttle < -0.05:
		if speed > 0.3:
			a = BRAKE * throttle
		else:
			a = ENGINE * 0.6 * throttle * clampf(1.0 + speed / REVERSE_TOP, 0.0, 1.0)
	if a > 0. and speed > 0. and shift_left > 0.:
		a *= 1.0-.42*sin(PI*shift_left/.28)
	if speed*a<0.: a *= grip
	elif a!=0.: a *= lerpf(1.,grip,.64)
	grade = clampf(sin(_pitch),-.18,.18)
	if absf(speed)>.55: a -= grade*7.5
	speed += a * delta
	var drag := (ROLL_ROAD if road else ROLL_ROUGH*(.69+.47*loose+.18*snow_cover)) + 0.0012 * speed * speed
	if absf(throttle)<.05 and gear>0: drag += .13*gear
	if not blade: drag += drift_depth*.46
	drag += cable_drag+.55*slush+(.31 if broken.has("hook") else 0.)+(.44 if broken.has("tyre") else 0.)
	if handbrake:
		drag += HANDBRAKE*grip
	if absf(throttle) < 0.05 or handbrake:
		speed = move_toward(speed, 0.0, drag * delta)
	else:
		speed -= signf(speed) * minf(drag * delta, absf(speed))
	# Steering gets heavier with speed, and the wheel comes back by itself.
	var lock := lerpf(MAX_STEER, 0.12, clampf(absf(speed) / 22.0, 0.0, 1.0))
	# Smaller initial keyboard corrections at speed, quick return to centre.
	var response := 1.05
	if driver == "player" and absf(steer_in) > .01 and steer*steer_in >= 0:
		response = lerpf(1.01,.56,smoothstep(4.,17.,absf(speed)))*lerpf(1.,grip,.6)
	steer = move_toward(steer, steer_in * lock, response * delta)
	# Bicycle model about the rear axles, so she pivots like a long truck.
	var rear := position + forward() * REAR_U
	rear += forward() * speed * delta
	_yaw_rate = -speed * tan(steer) / WHEELBASE
	yaw = wrapf(yaw + _yaw_rate * delta, -PI, PI)
	# Scrub sideways on loose ground. Preserve steering authority at low speed.
	var drift := 0.0
	if not road or handbrake or ice>0.:
		drift = clampf(speed*_yaw_rate*(.24 if handbrake or not road else .17*ice),-1.45,1.45)*smoothstep(3.,11.,absf(speed))
	_side_speed = lerpf(_side_speed,drift,1.-exp(-delta*(10.-ice*6. if road else 4.8)))
	var p := rear - forward() * REAR_U + right()*_side_speed*delta
	position = Vector3(p.x, position.y, p.z)


func _collide() -> void:
	if solids == null:
		return
	var f := forward()
	for fp in FOOTPRINT:
		var u: float = fp[0]
		var r: float = fp[1]
		var c := position + f * u
		for s: Vector3 in solids.query(c.x, c.z, r):
			var d := Vector2(c.x - s.x, c.z - s.y)
			var gap := d.length() - (r + s.z)
			if gap >= 0.0:
				continue
			var n := d.normalized() if d.length() > 0.001 else Vector2(f.x, f.z)
			position.x -= n.x * gap
			position.z -= n.y * gap
			var into := -(f.x * n.x + f.z * n.y) * speed
			if into > 0.5:
				speed *= 0.25
				_side_speed = 0.0
				if into > 4.0:
					damage((into - 4.0) * 2.5)
				collision_at.emit(c - Vector3(n.x,0,n.y)*r + Vector3.UP*1.4)
				crashed.emit(into)


## Sit her on the ground: height from the wheels, pitch and roll from the slope,
## and the body leaning against how she's accelerating and turning.
func _settle(delta: float) -> void:
	var f := forward()
	var rt := right()
	var track: float = RigBuilder.TRACK * RIG_SCALE
	var hf := (_h(f * FRONT_U - rt * track) + _h(f * FRONT_U + rt * track)) * 0.5
	var hr := (_h(f * REAR_U - rt * track) + _h(f * REAR_U + rt * track)) * 0.5
	var hl := (_h(f * FRONT_U - rt * track) + _h(f * REAR_U - rt * track)) * 0.5
	var hrt := (_h(f * FRONT_U + rt * track) + _h(f * REAR_U + rt * track)) * 0.5
	var y := (hf + hr) * 0.5 - (hf - hr) * (FRONT_U + REAR_U) / (2.0 * WHEELBASE)
	var k := 1.0 - exp(-12.0 * delta)
	position.y = lerpf(position.y, y, k)
	_pitch = lerp_angle(_pitch, atan2(hf - hr, WHEELBASE), k)
	_roll = lerp_angle(_roll, atan2(hrt - hl, 2.0 * track), k)
	transform.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.BACK, _roll)
	# Suspension: a spring that dives under braking and leans out of turns.
	if delta > 0.0:
		var acc := (speed - _prev_speed) / delta
		_prev_speed = speed
		var rough := loose*(1.24-.48*snow_cover)+.14*ice
		_surface_phase = wrapf(_surface_phase+speed*delta,0.,TAU*10.)
		var bump := (.003+.018*rough)*minf(absf(speed)/9.,1.)*(sin(_surface_phase*1.2)+.45*sin(_surface_phase*2.7))
		# Small translations of the eye only. Never override the player's look angles.
		if broken.has("tyre"): bump += sin(_spin)*.018*minf(1.,absf(speed)/3.)
		var lag := Vector3(clampf(speed*_yaw_rate*.004,-.036,.036),-bump*.28,clampf(acc*.006,-.058,.036))
		seat_offset = seat_offset.lerp(lag,1.-exp(-9.*delta))
		var target := Vector3(clampf(acc * 0.008, -0.069, 0.047), clampf(-speed * _yaw_rate * 0.007, -0.057, 0.057), bump)
		_sway_v += ((target - _sway) * 41.0 - _sway_v * 6.8) * delta
		_sway += _sway_v * delta
	body.rotation = Vector3(_sway.x, 0.0, _sway.y)
	body.position.y = _sway.z


func _h(offset: Vector3) -> float:
	var p := position + offset
	return Ground.height(p.x, p.z)


func drive_gear() -> String:
	if absf(speed)<.14: return "P" if handbrake or driver=="none" else "N"
	return "R" if speed<0. else str(gear+1)


func _animate(delta: float) -> void:
	# Wheel and gloves were authored in body space. Rotate about the sloping column.
	var axis := RigBuilder.Cockpit.AXIS.z
	var turn := Basis(axis, -steer*1.48)
	steering.transform = Transform3D(turn,RigBuilder.WHEEL_C-turn*RigBuilder.WHEEL_C)
	hands.transform = steering.transform
	RigBuilder.Cockpit.pose(hands)
	var ratios := Vector3(fuel*.01,absf(speed)*3.6/RigBuilder.Cockpit.MAX_KMH,charge*.01)
	for i in 3:
		var ratio := ratios[i]
		pointers[i].rotation.z = RigBuilder.Cockpit.SWEEP*(1.-2.*clampf(ratio,0.,1.))
	fuel_readout.text = str(ceili(fuel))
	charge_readout.text = str(ceili(charge))
	fuel_readout.modulate = Color("ff7644") if fuel<=15. else RigBuilder.Cockpit.BONE
	charge_readout.modulate = Color("ff7644") if charge<=15. else RigBuilder.Cockpit.BONE
	beam_lamp.text = "OUT" if brownout and lights_on else "ON" if lights_on else "OFF"
	beam_lamp.modulate = Color("ff6039") if brownout and lights_on else Color("84ffd3") if lights_on else Color("a9b1a3")
	gear_lamp.text = drive_gear()
	hull_lamp.text = str(roundi(hull))
	hull_lamp.modulate = Color("ff6039") if hull<35. else Color("ffe5ae")
	_spin -= (speed+wheelspin*6.) * delta / (RigBuilder.WHEEL_R * RIG_SCALE)
	for i in wheels.size():
		var w := wheels[i]
		var offset := right()*w.position.x*RIG_SCALE - forward()*w.position.z*RIG_SCALE
		var surface := _h(offset)-position.y-_pitch*(-w.position.z)*RIG_SCALE-_roll*w.position.x*RIG_SCALE
		var gravel := .007 if Ground.on_road(position.x,position.z) else .046
		var jolt := sin(_surface_phase*2.6+w.position.z*2.1+w.position.x)*gravel*minf(1.,absf(speed)*.14)
		compression[i] = lerpf(compression[i],clampf(surface+jolt,-.115,.115),1.-exp(-delta*23.))
		w.position.y = rest_height[i]+compression[i]
		w.rotation = Vector3(_spin, -steer if i < 2 else 0.0, 0.0)


## Dot follows the road: she aims at a point ahead on it and holds a speed.
func _autopilot() -> void:
	var ahead := position.z - 9.0 - absf(speed) * 0.7
	var target := Route.point(ahead) + Route.right(ahead) * Route.DRIVING_OFFSET
	var to := target - position
	var local_x := to.dot(right())
	var local_f := to.dot(forward())
	steer_in = clampf(atan2(local_x, maxf(local_f, 1.0)) * 2.2, -1.0, 1.0)
	var err := autopilot_speed - speed
	throttle = clampf(err * 0.5, -1.0, 1.0)
	handbrake = autopilot_speed <= 0.0 and absf(speed) < 0.5


## A box the size of her body, so you bump into her when you're on foot.
func _add_hull_collider() -> void:
	var hull_body := AnimatableBody3D.new()
	hull_body.name = "HullCollider"
	hull_body.sync_to_physics = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.7, 3.9, 11.6) * RIG_SCALE
	shape.shape = box
	shape.position = Vector3(0.0, 2.25, 1.08) * RIG_SCALE
	hull_body.add_child(shape)
	add_child(hull_body)
