class_name Controls
extends RefCounted

## Teclas e botões da seção 5 do GDD que o protótipo usa.

## Qualquer controle: o número que o sistema dá a cada um varia.
const ANY_GAMEPAD: int = -1
const KEYS: Dictionary[StringName, Array] = {
	&"left": [KEY_A],
	&"right": [KEY_D],
	&"up": [KEY_W],
	&"down": [KEY_S],
	&"jump": [KEY_SPACE],
	&"crouch": [KEY_CTRL],
	&"act": [KEY_E],
	&"turn_left": [KEY_Q],
	&"turn_right": [KEY_R],
}
const BUTTONS: Dictionary[StringName, JoyButton] = {
	&"jump": JOY_BUTTON_A,
	&"crouch": JOY_BUTTON_B,
	&"act": JOY_BUTTON_X,
	&"turn_left": JOY_BUTTON_LEFT_SHOULDER,
	&"turn_right": JOY_BUTTON_RIGHT_SHOULDER,
}
const STICK: Dictionary[StringName, Array] = {
	&"left": [JOY_AXIS_LEFT_X, -1.0],
	&"right": [JOY_AXIS_LEFT_X, 1.0],
	&"up": [JOY_AXIS_LEFT_Y, -1.0],
	&"down": [JOY_AXIS_LEFT_Y, 1.0],
}


static func register() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for key: Key in KEYS[action]:
			var event: InputEventKey = InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		if BUTTONS.has(action):
			var button: InputEventJoypadButton = InputEventJoypadButton.new()
			button.device = ANY_GAMEPAD
			button.button_index = BUTTONS[action]
			InputMap.action_add_event(action, button)
		if STICK.has(action):
			var stick: InputEventJoypadMotion = InputEventJoypadMotion.new()
			stick.device = ANY_GAMEPAD
			stick.axis = STICK[action][0]
			stick.axis_value = STICK[action][1]
			InputMap.action_add_event(action, stick)
