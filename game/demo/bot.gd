extends Node
## Plays the demo by itself, for testing and captures. Run it with
## `-- --bot=NAME` (see PLANS); add `--fixed-fps 30` so game time runs at a
## steady rate however slowly frames render. Screenshots go to out/demo/.
##
## A plan is a list of [seconds, command, args...]:
##   press ACTION [STRENGTH]   hold an input action
##   release ACTION            let it go
##   autosteer ON              steer along the road like a driver would
##   look YAW PITCH            look this way (degrees, relative to the truck
##                             unless you're on foot outside)
##   aim ID                    look straight at an interactable
##   use ID                    press interact; fails unless ID is in focus
##   do ID                     trigger an interaction directly
##   shot NAME                 save a screenshot (skipped when headless)
##   log                       print where everything is
##   choose N                  pick choice N (1-3) of the question on screen
##   lights ON                 Marge's lights on or off
##   track ON                  keep the gun's aim on the nearest Picker, with lead
##   face stilt                look at the nearest Stilt's head
##   menu ON                   open or close the pause menu
##   dot SPEED                 Dot takes the wheel at SPEED m/s
## With `--hq` after `--`, every frame renders at full size (for recording
## clips with --write-movie); otherwise frames between shots render small.
##   expect KEY VALUE          fail unless the director's beat or a story fact
##                             (wally, wren) equals VALUE
##   expect_min KEY N          fail unless a story fact (wrecked, hits) is >= N
##   quit
## Steps that wait: the plan's clock stops until they're true (or 150 s pass,
## which fails the run):
##   waitz Z                   Marge is past road position Z (z < Z)
##   waitspeed V               Marge is slower than V m/s
##   waitbeat NAME             the story has reached beat NAME
##   waitask                   a question is on screen
##   walkto ID                 walk up to an interactable (inside or outside)
##   walkrig X Z               on foot outside: walk to this point in Marge's
##                             frame (X right, Z back), to go round her

const PlayerScript := preload("res://game/demo/player.gd")
const Proxy := preload("res://game/demo/cabin_proxy.gd")
const Route := preload("res://game/world/route.gd")

const WAIT_LIMIT := 150.0
## Between screenshots the 3D view renders at this fraction of the window's
## resolution, so software rendering keeps up; each shot is taken at full size.
const FAST_SCALE := 0.25

const PLANS := {
	# Drive, get up and walk to the back, step out, look at her, climb back in,
	# go up the ladder to the roof and take the harpoon gun.
	"tour": [
		[0.2, "log"], [0.5, "press", "throttle"], [0.5, "autosteer", true],
		[3.0, "shot", "01_drive_seat"], [10.0, "log"], [12.0, "shot", "02_drive_speed"],
		[12.5, "look", 75.0, -8.0], [13.5, "shot", "03_drive_look_left"], [14.0, "look", 0.0, -6.0],
		[16.0, "release", "throttle"], [16.0, "press", "brake"], [18.2, "release", "brake"], [24.0, "log"],
		[24.5, "do", "leave_seat"], [25.0, "shot", "04_cabin_from_cab"],
		[25.2, "press", "move_forward"], [27.4, "release", "move_forward"], [27.6, "log"],
		[27.8, "aim", "door_out"], [28.2, "shot", "05_back_door"], [28.4, "use", "door_out"],
		[28.8, "look", 0.0, 4.0], [29.6, "shot", "06_outside_marge"], [30.0, "log"],
		[30.2, "aim", "door_in"], [30.6, "use", "door_in"], [31.0, "look", 0.0, 0.0],
		[31.2, "press", "move_forward"], [32.9, "release", "move_forward"], [33.0, "log"],
		[33.2, "aim", "ladder"], [33.6, "use", "ladder"], [34.0, "look", 0.0, -5.0], [34.6, "shot", "07_roof_deck"],
		[34.8, "aim", "turret"], [35.2, "use", "turret"], [35.6, "look", 160.0, 2.0], [36.4, "shot", "08_turret"],
		[36.6, "log"], [37.0, "quit"],
	],
	# The walking part of the tour without the drive: she's parked at the start.
	"walk": [
		[0.3, "log"], [0.5, "do", "leave_seat"], [0.8, "shot", "w01_cabin_from_cab"],
		[1.0, "press", "move_forward"], [3.2, "release", "move_forward"], [3.4, "log"],
		[3.6, "aim", "door_out"], [4.0, "shot", "w02_back_door"], [4.2, "use", "door_out"],
		[4.6, "look", 0.0, 4.0], [5.4, "shot", "w03_outside_marge"], [5.8, "log"],
		[6.0, "aim", "door_in"], [6.4, "use", "door_in"], [6.8, "look", 0.0, 0.0], [7.0, "log"],
		[7.2, "press", "move_forward"], [8.9, "release", "move_forward"], [9.0, "log"],
		[9.2, "aim", "ladder"], [9.6, "use", "ladder"], [10.0, "look", 0.0, -5.0], [10.6, "shot", "w04_roof_deck"],
		[10.8, "log"], [11.0, "aim", "turret"], [11.4, "use", "turret"], [11.8, "look", 160.0, 2.0],
		[12.6, "shot", "w05_turret"], [12.8, "log"],
		[13.0, "do", "leave_turret"], [13.4, "aim", "hatch"], [13.8, "use", "hatch"], [14.2, "log"],
		[14.4, "shot", "w06_back_inside"], [14.8, "quit"],
	],
	# Run it with --start=300: the Pickers, from the seat to June's gun, to the
	# Seam where they stop.
	"chase": [
		[0.2, "log"], [0.3, "press", "throttle"], [0.3, "autosteer", true],
		[0.4, "waitbeat", "chase"], [0.5, "log"], [3.0, "autosteer", false], [3.0, "release", "throttle"],
		[3.1, "do", "leave_seat"], [3.3, "walkto", "ladder"], [3.4, "use", "ladder"], [3.6, "log"],
		[3.8, "aim", "turret"], [4.0, "use", "turret"], [4.1, "track", true], [4.1, "press", "fire"],
		[5.0, "shot", "c01_gun"], [6.2, "shot", "c02_gun"], [7.5, "release", "fire"], [8.0, "log"],
		[8.1, "waitbeat", "crossing"], [8.2, "track", false], [8.2, "look", 180.0, -3.0],
		[9.5, "shot", "c03_seam_behind"], [11.5, "shot", "c04_pickers_stopped"], [12.0, "log"],
		[12.1, "waitbeat", "frostwood"], [12.2, "look", 0.0, 0.0], [13.0, "shot", "c05_frostwood"],
		[13.2, "expect_min", "wrecked", 1], [13.4, "quit"],
	],
	# Run it with --start=300: nobody shoots, so the Pickers ram her all the way
	# to the Seam.
	"rammed": [
		[0.2, "log"], [0.3, "press", "throttle", 0.7], [0.3, "autosteer", true],
		[5.0, "log"], [10.0, "log"], [15.0, "log"], [20.0, "log"], [25.0, "log"], [30.0, "log"],
		[30.5, "expect_min", "hits", 1], [31.0, "quit"],
	],
	# Run it with --start=-330: dark, lights off, she stops near a Stilt and it
	# walks in and strikes; then lights on and they freeze.
	"night": [
		[0.2, "log"], [0.3, "press", "throttle", 0.5], [0.3, "autosteer", true], [0.4, "lights", false],
		[3.0, "log"], [6.0, "log"], [6.5, "release", "throttle"], [6.5, "press", "brake"], [8.5, "release", "brake"],
		[9.0, "log"], [9.5, "do", "leave_seat"], [9.6, "do", "ladder"], [12.0, "log"], [15.0, "log"],
		[17.5, "face", "stilt"], [18.0, "log"], [18.5, "shot", "n01_dark"],
		[19.0, "expect_min", "struck", 1], [19.0, "lights", true], [19.5, "face", "stilt"], [21.0, "shot", "n02_lit"],
		[21.5, "log"], [30.0, "log"], [30.5, "quit"],
	],
	# The whole demo with choices: Wally, the chase on the gun, the crossing,
	# the night with the lights on, Wren in the bunk, the end card.
	"story": [
		[0.2, "log"], [1.0, "shot", "s00_title"], [5.0, "shot", "s01_june"], [6.0, "press", "throttle"], [6.0, "autosteer", true],
		[6.1, "waitz", 500.0], [6.2, "release", "throttle"], [6.2, "press", "brake"], [6.3, "waitspeed", 0.3],
		[6.4, "release", "brake"], [6.4, "autosteer", false], [6.5, "log"], [7.0, "do", "leave_seat"],
		[7.2, "walkto", "door_out"], [7.3, "use", "door_out"], [7.4, "walkrig", 3.6, 6.5], [7.5, "walkto", "wally"], [7.6, "log"],
		[7.7, "use", "wally"], [7.8, "waitask"], [8.0, "shot", "s02_wally"], [8.2, "choose", 2],
		[8.3, "waitbeat", "wally_done"], [8.35, "walkrig", 3.6, 7.0], [8.4, "walkto", "door_in"], [8.5, "use", "door_in"],
		[8.6, "walkto", "seat"], [8.7, "use", "seat"], [8.8, "log"],
		[9.0, "press", "throttle"], [9.0, "autosteer", true], [9.1, "waitbeat", "chase"],
		[12.0, "autosteer", false], [12.0, "release", "throttle"], [12.1, "do", "leave_seat"],
		[12.3, "walkto", "ladder"], [12.4, "use", "ladder"], [12.6, "aim", "turret"], [12.8, "use", "turret"],
		[12.9, "track", true], [12.9, "press", "fire"], [13.0, "log"],
		[13.1, "waitbeat", "frostwood"], [13.2, "release", "fire"], [13.2, "track", false], [13.3, "log"],
		[14.0, "lights", true], [14.1, "waitbeat", "to_end"], [14.2, "log"],
		[14.3, "do", "leave_turret"], [14.5, "aim", "hatch"], [14.7, "use", "hatch"], [14.8, "walkto", "bunk"],
		[14.9, "use", "bunk"], [15.0, "waitask"], [15.2, "shot", "s03_wren"], [15.4, "choose", 2],
		[15.5, "waitbeat", "end"], [19.0, "shot", "s04_end"], [19.1, "log"],
		[19.2, "expect", "wally", "rosa"], [19.2, "expect", "wren", "stay"], [19.3, "quit"],
	],
	# Run it with --start=540: the title card, then stop for Wally and talk.
	"wally": [
		[1.5, "shot", "x00_title"], [2.0, "press", "throttle"], [2.0, "autosteer", true],
		[2.1, "waitz", 500.0], [2.2, "release", "throttle"], [2.2, "press", "brake"], [2.3, "waitspeed", 0.3],
		[2.4, "release", "brake"], [2.4, "autosteer", false], [2.5, "do", "leave_seat"],
		[2.7, "walkto", "door_out"], [2.8, "use", "door_out"], [2.9, "walkrig", 3.6, 6.5], [3.0, "walkto", "wally"],
		[3.1, "use", "wally"], [3.2, "waitask"], [3.4, "shot", "x01_wally"], [3.6, "choose", 1],
		[3.7, "waitbeat", "wally_done"], [3.8, "expect", "wally", "blend"], [4.0, "quit"],
	],
	# Run it with --start=-540: Wren gives herself up, then the end card.
	"ending": [
		[0.3, "lights", true], [0.5, "press", "throttle", 0.6], [0.5, "autosteer", true],
		[0.6, "waitask"], [0.8, "shot", "x02_wren"], [1.0, "choose", 3], [1.1, "waitbeat", "end"],
		[5.5, "shot", "x03_end_card"], [5.6, "expect", "wren", "town"], [5.8, "quit"],
	],
	# For a clip (record with --hq and --write-movie), run with --start=255:
	# straight onto June's gun with Dot steering, the Pickers closing in.
	"clip_gun": [
		[0.1, "do", "leave_seat"], [0.12, "dot", 14.0], [0.15, "do", "ladder"], [0.2, "do", "turret"],
		[0.3, "track", true], [5.5, "press", "fire"], [7.0, "release", "fire"], [8.5, "press", "fire"],
		[10.0, "release", "fire"], [11.0, "press", "fire"], [13.0, "release", "fire"], [13.5, "log"], [14.0, "quit"],
	],
	# The pause menu, open and closed again.
	"menu": [
		[1.0, "menu", true], [1.6, "shot", "m01_pause_menu"], [2.0, "menu", false], [2.4, "quit"],
	],
	# Drive the whole road with nobody touching anything but the wheel.
	"drive": [
		[0.2, "log"], [0.5, "press", "throttle"], [0.5, "autosteer", true],
		[20.0, "log"], [40.0, "log"], [60.0, "log"], [62.0, "shot", "drive_end"], [62.5, "quit"],
	],
}

var demo: Node
var plan := ""
var _steps: Array = []
var _t := 0.0
var _autosteer := false
var _track := false
var _failures := 0
var _blocked := false
var _wait := 0.0
var _walking := false
var _headless := DisplayServer.get_name() == "headless"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_steps = PLANS.get(plan, []).duplicate()
	if _steps.is_empty():
		push_error("bot: no plan named " + plan)
		get_tree().quit(1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://out/demo"))
	if not _headless and not OS.get_cmdline_user_args().has("--hq"):
		get_viewport().scaling_3d_scale = FAST_SCALE


func _physics_process(delta: float) -> void:
	if _blocked:
		_wait += delta
		if _wait > WAIT_LIMIT:
			printerr("bot: FAIL waited %d s for %s" % [int(WAIT_LIMIT), str(_steps[0])])
			_failures += 1
			_blocked = false
			_log()
			_run([0.0, "quit"])
			return
	else:
		_t += delta
	while not _steps.is_empty() and float(_steps[0][0]) <= _t:
		var s: Array = _steps[0]
		if String(s[1]).begins_with("wait") or String(s[1]).begins_with("walk"):
			_blocked = not _done(s)
			if _blocked:
				break
			_wait = 0.0
		_steps.pop_front()
		_run(s)
	if _track:
		_aim_at_picker()
	if _autosteer:
		var marge: Node3D = demo.marge
		var fwd: Vector3 = marge.call("forward")
		var rt: Vector3 = marge.call("right")
		var ahead: float = marge.position.z - 12.0 - absf(float(marge.get("speed"))) * 0.8
		var to: Vector3 = Route.point(ahead) + Route.right(ahead) * 1.6 - marge.position
		var s := clampf(atan2(to.dot(rt), maxf(to.dot(fwd), 1.0)) * 2.4, -1.0, 1.0)
		Input.action_release("move_left")
		Input.action_release("move_right")
		if s > 0.02:
			Input.action_press("move_right", s)
		elif s < -0.02:
			Input.action_press("move_left", -s)


func _run(s: Array) -> void:
	var player: Node = demo.player
	match String(s[1]):
		"press":
			Input.action_press(s[2], float(s[3]) if s.size() > 3 else 1.0)
		"release":
			Input.action_release(s[2])
		"autosteer":
			_autosteer = s[2]
		"look":
			player.set("yaw", wrapf(deg_to_rad(float(s[2])), -PI, PI))
			player.set("pitch", deg_to_rad(float(s[3])))
		"aim":
			_aim(String(s[2]))
		"use":
			var f: Dictionary = player.get("focus")
			if f.get("id", "") != s[2]:
				printerr("bot: FAIL wanted focus on %s, have %s" % [s[2], f.get("id", "nothing")])
				_failures += 1
			else:
				player.emit_signal("interacted", s[2])
		"do":
			player.emit_signal("interacted", s[2])
		"shot":
			_shot(String(s[2]))
		"log":
			_log()
		"choose":
			var hud: Node = demo.hud
			if not hud.call("asking"):
				printerr("bot: FAIL no question to answer")
				_failures += 1
			else:
				hud.call("_pick", int(s[2]) - 1)
		"lights":
			demo.marge.call("set_lights", bool(s[2]))
		"track":
			_track = s[2]
		"face":
			_face_stilt()
		"dot":
			demo.marge.set("driver", "dot")
			demo.marge.set("autopilot_speed", float(s[2]))
		"menu":
			if bool(s[2]):
				demo.menu.call("open")
			else:
				demo.menu.call("close")
		"expect":
			var got := _fact(String(s[2]))
			if got != String(s[3]):
				printerr("bot: FAIL expected %s = %s, got %s" % [s[2], s[3], got])
				_failures += 1
		"expect_min":
			var n := int(_fact(String(s[2])))
			if n < int(s[3]):
				printerr("bot: FAIL expected %s >= %d, got %d" % [s[2], int(s[3]), n])
				_failures += 1
		"quit":
			print("bot: done, %d failure(s)" % _failures)
			get_tree().quit(1 if _failures > 0 else 0)


## Whether a waiting step is done. `walkto` walks while it isn't.
func _done(s: Array) -> bool:
	var marge: Node3D = demo.marge
	match String(s[1]):
		"waitz":
			return marge.position.z < float(s[2])
		"waitspeed":
			return absf(float(marge.get("speed"))) < float(s[2])
		"waitbeat":
			return String(demo.director.get("beat")) == String(s[2])
		"waitask":
			return bool(demo.hud.call("asking"))
		"walkrig":
			var marge3: Node3D = demo.marge
			var goal: Vector3 = marge3.global_transform * Vector3(float(s[2]), 0.0, float(s[3]))
			var eye: Vector3 = (demo.player.call("view_transform") as Transform3D).origin
			var to := goal - eye
			demo.player.set("yaw", atan2(-to.x, -to.z))
			demo.player.set("pitch", 0.0)
			if Vector2(to.x, to.z).length() < 0.8:
				Input.action_release("move_forward")
				_walking = false
				return true
			if not _walking:
				Input.action_press("move_forward")
				_walking = true
			return false
		"walkto":
			var it := _find(String(s[2]))
			if it.is_empty():
				return false
			_aim(String(s[2]))
			var gap := _gap(it)
			var reach: float = it.get("reach", 1.8)
			var focused: bool = (demo.player.get("focus") as Dictionary).get("id", "") == s[2]
			if gap < reach * 0.6 or (focused and gap < reach * 0.85):
				if _walking:
					Input.action_release("move_forward")
					_walking = false
				return true
			if not _walking:
				Input.action_press("move_forward")
				_walking = true
			return false
	return true


func _find(id: String) -> Dictionary:
	for it: Dictionary in demo.player.get("interactables"):
		if it["id"] == id:
			return it
	return {}


## Distance from your eye to an interactable, ignoring height.
func _gap(it: Dictionary) -> float:
	var view: Transform3D = demo.player.call("view_transform")
	var target: Vector3 = Vector3(it["pos"])
	if it["frame"] == "rig":
		target = (demo.marge.get("body") as Node3D).global_transform * target
	var d := target - view.origin
	return Vector2(d.x, d.z).length()


func _fact(key: String) -> String:
	if key == "beat":
		return String(demo.director.get("beat"))
	return str((demo.director.get("facts") as Dictionary).get(key, ""))


## Aim June's gun at the nearest live Picker, leading it and allowing for drop.
func _aim_at_picker() -> void:
	var player: Node = demo.player
	var marge: Node3D = demo.marge
	var view: Transform3D = player.call("view_transform")
	var best: Dictionary = {}
	var best_d := INF
	for b: Dictionary in demo.pickers.get("buggies"):
		if b["state"] == "wreck":
			continue
		var d: float = view.origin.distance_to(Vector3(b["pos"]))
		if d < best_d:
			best_d = d
			best = b
	if best.is_empty():
		return
	var t := best_d / 95.0
	var yaw: float = best["yaw"]
	var bvel := Vector3(-sin(yaw), 0.0, -cos(yaw)) * float(best["speed"])
	var mvel: Vector3 = Vector3(marge.call("forward")) * float(marge.get("speed"))
	var target: Vector3 = Vector3(best["pos"]) + Vector3(0.0, 0.9, 0.0) + (bvel - mvel) * t + Vector3.UP * 2.5 * t * t
	var body_xf: Transform3D = (marge.get("body") as Node3D).global_transform
	var d := body_xf.basis.inverse() * (target - view.origin)
	player.set("yaw", atan2(-d.x, -d.z))
	player.set("pitch", asin(clampf(d.normalized().y, -1.0, 1.0)))


## Look at the nearest Stilt's head (relative to the truck, from aboard).
func _face_stilt() -> void:
	var marge: Node3D = demo.marge
	var best := Vector3.INF
	for st: Dictionary in demo.night.get("stilts"):
		var p: Vector3 = st["pos"]
		if best == Vector3.INF or p.distance_to(marge.position) < best.distance_to(marge.position):
			best = p
	var view: Transform3D = demo.player.call("view_transform")
	var d := (best + Vector3.UP * 3.5) - view.origin
	if int(demo.player.get("mode")) != PlayerScript.Mode.WORLD:
		d = (marge.get("body") as Node3D).global_transform.basis.inverse() * d
	demo.player.set("yaw", atan2(-d.x, -d.z))
	demo.player.set("pitch", asin(clampf(d.normalized().y, -1.0, 1.0)))


## Point the view at an interactable.
func _aim(id: String) -> void:
	var player: Node = demo.player
	var marge: Node3D = demo.marge
	for it: Dictionary in player.get("interactables"):
		if it["id"] != id:
			continue
		var view: Transform3D = player.call("view_transform")
		var body_xf: Transform3D = (marge.get("body") as Node3D).global_transform
		var target: Vector3 = Vector3(it["pos"])
		if it["frame"] == "rig":
			target = body_xf * target
		var d := target - view.origin
		if int(player.get("mode")) != PlayerScript.Mode.WORLD:
			d = body_xf.basis.inverse() * d
		player.set("yaw", atan2(-d.x, -d.z))
		player.set("pitch", asin(clampf(d.normalized().y, -1.0, 1.0)))
		return
	printerr("bot: no interactable " + id)
	_failures += 1


func _shot(shot_name: String) -> void:
	if _headless:
		return
	var vp := get_viewport()
	vp.scaling_3d_scale = 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if not OS.get_cmdline_user_args().has("--hq"):
		vp.scaling_3d_scale = FAST_SCALE
	var path := "res://out/demo/%s.png" % shot_name
	img.save_png(ProjectSettings.globalize_path(path))
	print("bot: shot ", path)


func _log() -> void:
	var marge: Node3D = demo.marge
	var player: Node3D = demo.player
	print("bot: t=%.1f marge z=%.1f x-road=%.1f speed=%.1f hull=%.0f driver=%s lights=%s | player mode=%s pos=%s focus=%s" % [
		_t, marge.position.z, marge.position.x - Route.x_at(marge.position.z), float(marge.get("speed")),
		float(marge.get("hull")), marge.get("driver"), marge.get("lights_on"), PlayerScript.Mode.keys()[int(player.get("mode"))],
		str(player.global_position.snapped(Vector3.ONE * 0.01)), (player.get("focus") as Dictionary).get("id", "-")])
	var night: Node = demo.night
	var near := INF
	for st: Dictionary in night.get("stilts"):
		var off: Vector3 = Vector3(st["pos"]) - marge.position
		near = minf(near, Vector2(off.x, off.z).length())
	print("bot:   beat=%s facts=%s pickers=%d night=%.2f nearest-stilt=%.0f" % [
		demo.director.get("beat"), str(demo.director.get("facts")), int(demo.pickers.call("alive")),
		float(night.get("night")), near])
