extends CharacterBody3D
## You, in first person. Four ways to be:
##   SEAT    at Marge's wheel: you drive, your arms on the wheel, free look
##   TURRET  on June's harpoon gun on the roof: the gun follows your aim
##   RIG     on foot aboard Marge, inside or on the roof deck. You walk in the
##           still copy of her (cabin_proxy.gd), and the camera puts you back
##           in the moving truck
##   WORLD   on foot outside, on the ground
## The camera isn't a child: it's placed every frame from whichever frame
## you're in, so nothing fights the truck's motion.
##
## Interaction: the scene gives `interactables`, each a Dictionary with
## "id", "frame" ("rig" for a point on Marge, "world"), "pos", "prompt",
## "reach" and optional "modes" (which of the four you must be in). The one
## you look at most directly, within reach, is `focus`; pressing interact
## emits `interacted(id)`.

signal interacted(id: String)

const Proxy := preload("res://game/demo/cabin_proxy.gd")
const RigBuilder := preload("res://game/vehicle/rig_builder.gd")
const Ground := preload("res://game/demo/ground.gd")
const MargeScript := preload("res://game/demo/marge.gd")

enum Mode { SEAT, TURRET, RIG, WORLD }

const RIG_SCALE := MargeScript.RIG_SCALE
const EYE := 1.62
const WALK := 2.4
const RUN := 5.0
const GRAVITY := 18.0
const JUMP := 4.6
## Where your eye sits on the harpoon gun, in the turret's frame.
const TURRET_EYE := Vector3(0.0, 1.76, 0.68)

var capsule := CollisionShape3D.new()
var mode := Mode.SEAT
var marge: MargeScript
var camera: Camera3D
var interactables: Array[Dictionary] = []
var focus: Dictionary = {}
## No walking or interacting (conversations, cutscenes). You can still look.
var frozen := false
var resting := false
## Look angles in radians. In SEAT and RIG yaw is relative to the truck.
var yaw := 0.0
var pitch := 0.0

var reduce_shake := false
var mouse_sensitivity := 0.0022
var stick_speed := 2.6
var invert_y := false
var head_bob := true
var conversation_frame: Node3D
var closeup := Transform3D.IDENTITY
var blend := 0.0
var base_fov := 75.0

var _bob_t := 0.0
var recoil := 0.0
var recoil_speed := 0.0
var _braking := false
var _shake := 0.0
var _shake_t := 0.0


func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.75
	var cs := capsule
	cs.shape = shape
	cs.position.y = 0.875
	add_child(cs)
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed("change_view"):
		switch_view()
	elif event is InputEventMouseMotion and not conversation_frame:
		var m := event as InputEventMouseMotion
		_look(-m.relative.x * mouse_sensitivity, -m.relative.y * mouse_sensitivity * (-1.0 if invert_y else 1.0))
	elif event.is_action_pressed("interact") and not frozen:
		if resting:
			interacted.emit("camp_seat")
		elif not focus.is_empty():
			interacted.emit(String(focus["id"]))
		elif mode == Mode.SEAT:
			interacted.emit("leave_seat")
		elif mode == Mode.TURRET:
			interacted.emit("leave_turret")
		get_viewport().set_input_as_handled()


var exterior := false
var orbit := 0.
var elevation := .37
var follow_yaw := 0.
var untouched := 0.
var clearance := 0.


func switch_view() -> void:
	if frozen or mode!=Mode.SEAT or conversation_frame: return
	exterior = not exterior
	orbit = 0.
	elevation = .37
	follow_yaw = marge.yaw
	untouched = 0.
	yaw = 0.
	clearance = 0.
	pitch = deg_to_rad(-6.)


func _outside(dt: float) -> Transform3D:
	var pose := marge.get_global_transform_interpolated()
	untouched += dt
	if untouched>1.8 and absf(marge.speed)>2.:
		orbit = lerp_angle(orbit,0.,1.-exp(-dt*3.))
		elevation = lerpf(elevation,.37,1.-exp(-dt*3.))
	follow_yaw = lerp_angle(follow_yaw,pose.basis.get_euler().y,1.-exp(-dt*6.5))
	var bearing := Basis(Vector3.UP,follow_yaw+orbit)
	var forward := -bearing.z
	var pivot := pose.origin+Vector3.UP*2.8
	var length := 15.8+(0. if reduce_shake else minf(absf(marge.speed)*.095,2.))
	var eye := pivot-forward*length*cos(elevation)+Vector3.UP*length*sin(elevation)
	# Raise the boom over the verge and dune crests.
	for weight: float in [.45,.68,.84,1.]:
		var at := pivot.lerp(eye,weight)
		eye.y += maxf(0.,Ground.height(at.x,at.z)+1.4-at.y)/weight
	# Keep nearby trees, rocks and roadside posts out of the center of the view.
	if marge.solids:
		var lift := 0.
		var span := eye-pivot
		var flat := Vector2(span.x,span.z)
		for obstacle: Vector3 in marge.solids.query(pivot.x,pivot.z,length):
			var offset := Vector2(obstacle.x-pivot.x,obstacle.y-pivot.z)
			var u := clampf(offset.dot(flat)/flat.length_squared(),.28,1.)
			var gap := (flat*u-offset).length()-obstacle.z
			if gap<1.:
				lift = maxf(lift,maxf(0.,pivot.y+6.7-eye.y)*(1.-smoothstep(-.3,1.,gap)))
		clearance = lerpf(clearance,lift,1.-exp(-dt*7.))
		eye.y += clearance
	var aim := pivot+forward*3.8
	return Transform3D(Basis.looking_at(aim-eye),eye)


func _look(dyaw: float, dpitch: float) -> void:
	if exterior and mode==Mode.SEAT and not frozen:
		orbit = wrapf(orbit+dyaw,-PI,PI)
		elevation = clampf(elevation-dpitch,.055,.81)
		untouched = 0.
		return
	yaw = yaw + dyaw if mode == Mode.SEAT else wrapf(yaw + dyaw, -PI, PI)
	pitch += dpitch
	match mode:
		Mode.SEAT:
			yaw = clampf(yaw, deg_to_rad(-115.0), deg_to_rad(115.0))
			pitch = clampf(pitch, deg_to_rad(-55.0), deg_to_rad(50.0))
		Mode.TURRET:
			pitch = clampf(pitch, deg_to_rad(-60.0), deg_to_rad(30.0))
		_:
			pitch = clampf(pitch, deg_to_rad(-85.0), deg_to_rad(85.0))


func kick() -> void:
	if not reduce_shake:
		recoil_speed = 2.8
	if not Input.get_connected_joypads().is_empty():
		Input.start_joy_vibration(Input.get_connected_joypads()[0],.45,.84,.13)


func shake(amount: float) -> void:
	_shake = 0.0 if reduce_shake else maxf(_shake, amount)


func _physics_process(delta: float) -> void:
	var stick := Vector2(Input.get_axis("look_right", "look_left"), Input.get_axis("look_down", "look_up"))
	if stick.length() > 0.05 and not conversation_frame:
		_look(stick.x * stick_speed * delta, stick.y * stick_speed * delta * (-1.0 if invert_y else 1.0))
	match mode:
		Mode.SEAT:
			_drive_input()
		Mode.TURRET:
			pass
		_:
			_walk(delta)
	_pick_focus()


func _drive_input() -> void:
	if frozen or marge.camping:
		marge.throttle = 0.0
		marge.steer_in = 0.0
		marge.handbrake = true
		return
	marge.throttle = Input.get_axis("brake", "throttle")
	# Require a fresh press for reverse after a forward stop.
	if not Input.is_action_pressed("brake"):
		_braking = false
	elif marge.speed > 0.3:
		_braking = true
	if _braking and marge.speed <= .30:
		marge.throttle = 0.0
		marge.speed = 0.0
	marge.steer_in = Input.get_axis("move_left", "move_right")
	marge.handbrake = Input.is_action_pressed("handbrake")


func _walk(delta: float) -> void:
	if resting: return
	var input := Vector2.ZERO
	if not frozen:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var speed := RUN if Input.is_action_pressed("sprint") and mode == Mode.WORLD else WALK
	var units := 1.0 / RIG_SCALE if mode == Mode.RIG else 1.0
	var dir := Basis(Vector3.UP, yaw) * Vector3(input.x, 0.0, input.y)
	velocity.x = dir.x * speed * units
	velocity.z = dir.z * speed * units
	if is_on_floor():
		if Input.is_action_just_pressed("jump") and not frozen:
			velocity.y = JUMP * units
	else:
		velocity.y -= GRAVITY * delta * units
	move_and_slide()
	if is_on_floor() and input.length() > 0.1:
		_bob_t += delta * speed * 3.4
	# Fell off the world, or off the truck: put us somewhere safe.
	if mode == Mode.RIG and global_position.y < Proxy.ORIGIN.y - 5.0:
		global_position = Proxy.at(-3.0, 1.45, 0.0)
		velocity = Vector3.ZERO
	if mode == Mode.WORLD:
		var g := Ground.height(global_position.x, global_position.z)
		if global_position.y < g - 2.0:
			global_position.y = g + 0.1
			velocity.y = 0.0


## Where the camera is and which way it looks, in world space.
func view_transform() -> Transform3D:
	var look := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var body_xf: Transform3D = marge.body.get_global_transform_interpolated()
	match mode:
		Mode.SEAT:
			return Transform3D(body_xf.basis.orthonormalized() * look, body_xf * (RigBuilder.DRIVER_EYE + (Vector3.ZERO if reduce_shake else marge.seat_offset)))
		Mode.TURRET:
			var t: Node3D = marge.turret
			var txf := body_xf * Transform3D(Basis(Vector3.UP,yaw),t.position)
			return Transform3D(txf.basis.orthonormalized() * Basis(Vector3.RIGHT, pitch), txf * (TURRET_EYE + Vector3(0,_lift(),-1.18*smoothstep(.24,.94,-pitch))))
		Mode.RIG:
			var local := get_global_transform_interpolated().origin - Proxy.ORIGIN + Vector3(0.0, EYE / RIG_SCALE, 0.0)
			return Transform3D(body_xf.basis.orthonormalized() * look, body_xf * local)
		_:
			return Transform3D(look, get_global_transform_interpolated().origin + Vector3(0.0, 1.18 if resting else EYE, 0.0))


# The telescoping support rises as the gunner leans over the side rail.
func _lift() -> float:
	return 1.86*smoothstep(.12,1.05,-pitch)


func sync_launcher() -> void:
	if mode == Mode.TURRET:
		marge.turret.rotation.y = yaw
		var cradle := marge.turret.get_node("TurretMesh") as Node3D
		cradle.rotation.x = clampf(pitch,-1.05,.65)
		var hinge := Vector3(0,.82,0)
		cradle.position = hinge - cradle.basis * hinge + Vector3.UP*_lift()
		marge.turret.get_node("Pedestal").scale.y = 1.+_lift()/.8


func _process(delta: float) -> void:
	if marge == null or camera == null:
		return
	sync_launcher()
	if mode!=Mode.SEAT or frozen or conversation_frame: exterior = false
	var xf := _outside(delta) if exterior else view_transform()
	if head_bob and (mode == Mode.RIG or mode == Mode.WORLD):
		xf.origin += xf.basis * Vector3(cos(_bob_t * 0.5) * 0.02, absf(sin(_bob_t)) * 0.035, 0.0)
	_shake_t += delta * 40.0
	if _shake > 0.001:
		xf.origin += xf.basis * Vector3(sin(_shake_t * 1.3), sin(_shake_t * 1.7 + 1.0), 0.0) * _shake * 0.06
		_shake = move_toward(_shake, 0.0, delta * 2.5)
	# Apply kick to the view only. It returns to the original aim before reload.
	var dt := minf(delta,.032)
	recoil_speed += (-260.0 * recoil - 23.0 * recoil_speed)*dt
	recoil += recoil_speed*dt
	if mode == Mode.TURRET and not reduce_shake:
		xf.origin += xf.basis.z*recoil*1.65
		xf.basis *= Basis(Vector3.RIGHT, recoil*.74)
	if conversation_frame:
		var shot := conversation_frame.get_global_transform_interpolated()*closeup
		xf = xf.interpolate_with(shot.orthonormalized(),blend)
	if rung>0.:
		rung = maxf(0.,rung-delta)
		if mode==Mode.RIG and not frozen:
			var t := 1.-rung/.68
			xf = (marge.body.global_transform*ladder_start).interpolate_with(xf,smoothstep(0.,1.,t))
			xf.origin += xf.basis.x*.052*sin(t*TAU*2.)*sin(t*PI)
	if raid_weight>0.:
		xf.origin = xf.origin.lerp(raid_eye,raid_weight)
		if not reduce_shake: xf.origin.y += sin(raid_weight*PI)*.77
		xf.basis = xf.basis.slerp(Basis(Vector3.UP,marge.yaw)*Basis(Vector3.RIGHT,-.83),raid_weight)
	camera.global_transform = xf
	camera.fov = lerpf(62. if exterior else base_fov,49.0,blend)


func frame_speaker(frame: Node3D, eye: Vector3, point: Vector3) -> void:
	conversation_frame = frame
	closeup = Transform3D(Basis.looking_at(point-eye),eye)
	await create_tween().set_trans(Tween.TRANS_SINE).tween_property(self,"blend",1.0,.05 if reduce_shake else .46).finished


func release_view() -> void:
	await create_tween().set_trans(Tween.TRANS_SINE).tween_property(self,"blend",0.0,.05 if reduce_shake else .33).finished
	conversation_frame = null


## Into the driver's seat.
func sit() -> void:
	mode = Mode.SEAT
	yaw = 0.0
	pitch = deg_to_rad(-6.0)
	velocity = Vector3.ZERO
	marge.driver = "player"


## Out of the seat, standing in the cabin behind the cab.
func stand_from_seat() -> void:
	exterior = false
	mode = Mode.RIG
	_place(Proxy.at(2.0, 1.42, -0.2))
	yaw = PI
	pitch = -.12


var raid_weight := 0.
var raid_eye := Vector3.ZERO
var rung := 0.
var ladder_start := Transform3D.IDENTITY

func _grip() -> void:
	if reduce_shake: return
	ladder_start = marge.body.global_transform.affine_inverse()*camera.global_transform
	rung = .68

func climb_to_roof() -> void:
	_grip()
	mode = Mode.RIG
	_place(Proxy.at(-0.7, Proxy.ROOF + 0.02, 0.15))
	yaw = PI
	pitch = -.19


func climb_down() -> void:
	_grip()
	mode = Mode.RIG
	_place(Proxy.at(-0.05, 1.42, -0.5))
	yaw = PI
	pitch = -.12


func man_turret() -> void:
	mode = Mode.TURRET
	pitch = deg_to_rad(-7.0)
	yaw = marge.turret.rotation.y


func leave_turret() -> void:
	pitch = 0.
	sync_launcher()
	mode = Mode.RIG
	_place(Proxy.at(0.2, Proxy.ROOF + 0.02, 0.0))
	# Look at the hatch instead of keeping the last gun elevation.
	var to_hatch := Vector3(-.95, .03-EYE/RIG_SCALE, .7)
	yaw = atan2(-to_hatch.x,-to_hatch.z)
	pitch = atan2(to_hatch.y,Vector2(to_hatch.x,to_hatch.z).length())


## Out of the back door onto the ground.
func step_outside() -> void:
	var p: Vector3 = marge.model.global_transform * Vector3(0.6, 0.0, 8.1)
	p.y = Ground.height(p.x, p.z) + 0.05
	yaw = wrapf(PI + marge.yaw, -PI, PI)
	pitch = -.08
	mode = Mode.WORLD
	_place(p)


## In through the back door.
func step_inside() -> void:
	yaw = 0.0
	pitch = -.10
	mode = Mode.RIG
	_place(Proxy.at(-6.1, 1.42, 0.0))


func _place(p: Vector3) -> void:
	# The static cabin proxy uses original rig coordinates. Keep the player
	# the same physical size inside and out, including head clearance.
	var units := 1.0 / RIG_SCALE if mode == Mode.RIG else 1.0
	var shape := capsule.shape as CapsuleShape3D
	shape.height = 1.75 * units
	shape.radius = .3 * units
	capsule.position.y = shape.height * .5
	global_position = p
	velocity = Vector3.ZERO
	reset_physics_interpolation()


## Which interactable you're looking at, if any.
func _pick_focus() -> void:
	focus = {}
	if frozen or camera == null:
		return
	var xf := view_transform()
	var body_inv: Transform3D = marge.body.global_transform.affine_inverse()
	var best := 0.0
	for it in interactables:
		var modes: Array = it.get("modes", [])
		if not modes.is_empty() and not modes.has(Mode.keys()[mode]):
			continue
		var eye := xf.origin
		var dir := -xf.basis.z
		if it["frame"] == "rig":
			eye = body_inv * eye
			dir = body_inv.basis * dir
		var to: Vector3 = Vector3(it["pos"]) - eye
		var dist := to.length()
		if dist > float(it.get("reach", 1.8)):
			continue
		var facing := dir.normalized().dot(to / maxf(dist, 0.001))
		var radius := float(it.get("radius",.45))
		var need := cos(clampf(radius / maxf(dist, 0.3), 0.18, 0.9))
		if facing > need and facing > best:
			best = facing
			focus = it
