class_name Keys
## The keys and the pad.

const KEYS := {
	&"forward": [KEY_W, KEY_UP], &"back": [KEY_S, KEY_DOWN], &"left": [KEY_A, KEY_LEFT], &"right": [KEY_D, KEY_RIGHT],
	&"jump": [KEY_SPACE], &"sprint": [KEY_SHIFT], &"slide": [KEY_C, KEY_CTRL], &"dash": [KEY_E, KEY_Q], &"walk": [KEY_CAPSLOCK], &"roll": [KEY_F],
	&"change_who": [KEY_F2], &"start_again": [KEY_R], &"menu": [KEY_ESCAPE, KEY_TAB], &"show_data": [KEY_F3], &"show_bones": [KEY_F4],
}
const BUTTONS := {
	&"jump": JOY_BUTTON_A, &"slide": JOY_BUTTON_B, &"roll": JOY_BUTTON_X, &"dash": JOY_BUTTON_LEFT_SHOULDER, &"sprint": JOY_BUTTON_RIGHT_SHOULDER,
	&"change_who": JOY_BUTTON_Y, &"start_again": JOY_BUTTON_BACK, &"menu": JOY_BUTTON_START,
}
const STICKS := {
	&"left": [JOY_AXIS_LEFT_X, -1.0], &"right": [JOY_AXIS_LEFT_X, 1.0], &"forward": [JOY_AXIS_LEFT_Y, -1.0], &"back": [JOY_AXIS_LEFT_Y, 1.0],
}


static func make() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for code: Key in KEYS[action]:
			var k := InputEventKey.new()
			k.physical_keycode = code
			InputMap.action_add_event(action, k)
		if BUTTONS.has(action):
			var b := InputEventJoypadButton.new()
			b.button_index = BUTTONS[action]
			InputMap.action_add_event(action, b)
		if STICKS.has(action):
			var m := InputEventJoypadMotion.new()
			m.axis = STICKS[action][0]
			m.axis_value = STICKS[action][1]
			InputMap.action_add_event(action, m)
