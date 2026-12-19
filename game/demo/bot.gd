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
##   shot NAME                 save a screenshot
##   log                       print where everything is
##   quit

const PlayerScript := preload("res://game/demo/player.gd")
const Proxy := preload("res://game/demo/cabin_proxy.gd")
const Route := preload("res://game/world/route.gd")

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
var _failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_steps = PLANS.get(plan, []).duplicate()
	if _steps.is_empty():
		push_error("bot: no plan named " + plan)
		get_tree().quit(1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://out/demo"))


func _physics_process(delta: float) -> void:
	_t += delta
	while not _steps.is_empty() and float(_steps[0][0]) <= _t:
		var s: Array = _steps.pop_front()
		_run(s)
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
				demo.call("_on_interact", s[2])
		"do":
			demo.call("_on_interact", s[2])
		"shot":
			_shot(String(s[2]))
		"log":
			_log()
		"quit":
			print("bot: done, %d failure(s)" % _failures)
			get_tree().quit(1 if _failures > 0 else 0)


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
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "res://out/demo/%s.png" % shot_name
	img.save_png(ProjectSettings.globalize_path(path))
	print("bot: shot ", path)


func _log() -> void:
	var marge: Node3D = demo.marge
	var player: Node3D = demo.player
	print("bot: t=%.1f marge z=%.1f x-road=%.1f speed=%.1f hull=%.0f driver=%s | player mode=%s pos=%s focus=%s" % [
		_t, marge.position.z, marge.position.x - Route.x_at(marge.position.z), float(marge.get("speed")),
		float(marge.get("hull")), marge.get("driver"), PlayerScript.Mode.keys()[int(player.get("mode"))],
		str(player.global_position.snapped(Vector3.ONE * 0.01)), (player.get("focus") as Dictionary).get("id", "-")])
