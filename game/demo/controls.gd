extends RefCounted
## The demo's controls, keyboard and mouse plus a gamepad. They're added when
## the game starts, so project.godot stays readable. Rebinding comes later.

## Action: [keys], [gamepad buttons], [gamepad axis, direction], [mouse buttons].
const BINDINGS := {
	"move_forward": [[KEY_W, KEY_UP], [], [JOY_AXIS_LEFT_Y, -1.0], []],
	"move_back": [[KEY_S, KEY_DOWN], [], [JOY_AXIS_LEFT_Y, 1.0], []],
	"move_left": [[KEY_A, KEY_LEFT], [], [JOY_AXIS_LEFT_X, -1.0], []],
	"move_right": [[KEY_D, KEY_RIGHT], [], [JOY_AXIS_LEFT_X, 1.0], []],
	"throttle": [[KEY_W, KEY_UP], [], [JOY_AXIS_TRIGGER_RIGHT, 1.0], []],
	"brake": [[KEY_S, KEY_DOWN], [], [JOY_AXIS_TRIGGER_LEFT, 1.0], []],
	"look_left": [[], [], [JOY_AXIS_RIGHT_X, -1.0], []],
	"look_right": [[], [], [JOY_AXIS_RIGHT_X, 1.0], []],
	"look_up": [[], [], [JOY_AXIS_RIGHT_Y, -1.0], []],
	"look_down": [[], [], [JOY_AXIS_RIGHT_Y, 1.0], []],
	"jump": [[KEY_SPACE], [JOY_BUTTON_A], [], []],
	"handbrake": [[KEY_SPACE], [JOY_BUTTON_B], [], []],
	"sprint": [[KEY_SHIFT], [JOY_BUTTON_LEFT_STICK], [], []],
	"interact": [[KEY_E], [JOY_BUTTON_X], [], []],
	"lights": [[KEY_F], [JOY_BUTTON_Y], [], []],
	"change_view": [[KEY_C], [JOY_BUTTON_DPAD_LEFT], [], []],
	"mirror": [[KEY_M], [JOY_BUTTON_LEFT_SHOULDER], [], []],
	"wipe": [[KEY_V], [JOY_BUTTON_A], [], []],
	"camp": [[KEY_K], [JOY_BUTTON_DPAD_DOWN], [], []],
	"horn": [[KEY_H], [JOY_BUTTON_RIGHT_STICK], [], []],
	"fire": [[], [JOY_BUTTON_RIGHT_SHOULDER], [JOY_AXIS_TRIGGER_RIGHT, 1.0], [MOUSE_BUTTON_LEFT]],
	"advance": [[KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_BACK], [], []],
	"choice_1": [[KEY_1], [JOY_BUTTON_DPAD_UP], [], []],
	"choice_2": [[KEY_2], [JOY_BUTTON_DPAD_RIGHT], [], []],
	"choice_3": [[KEY_3], [JOY_BUTTON_DPAD_DOWN], [], []],
	"pause": [[KEY_ESCAPE], [JOY_BUTTON_START], [], []],
}


static func setup() -> void:
	for action: String in BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.25)
		var b: Array = BINDINGS[action]
		for key: int in b[0]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)
		for button: int in b[1]:
			var e := InputEventJoypadButton.new()
			e.button_index = button
			InputMap.action_add_event(action, e)
		var axis: Array = b[2]
		if not axis.is_empty():
			var e := InputEventJoypadMotion.new()
			e.axis = axis[0]
			e.axis_value = axis[1]
			InputMap.action_add_event(action, e)
		for button: int in b[3]:
			var e := InputEventMouseButton.new()
			e.button_index = button
			InputMap.action_add_event(action, e)
