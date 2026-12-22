extends GdUnitTestSuite

## US-11: o sistema pode dar qualquer número ao controle, não só o 0.


func before_test() -> void:
	Controls.register()


func _button(device: int, button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _stick(device: int, axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_every_button_works_on_any_gamepad() -> void:
	for device: int in [0, 3]:
		for action: StringName in Controls.BUTTONS:
			_button(device, Controls.BUTTONS[action], true)
			var pressed: bool = Input.is_action_pressed(action)
			_button(device, Controls.BUTTONS[action], false)
			var hint: String = "%s no controle %d" % [action, device]
			assert_bool(pressed).override_failure_message(hint).is_true()
			assert_bool(Input.is_action_pressed(action)).is_false()


func test_the_stick_walks_on_any_gamepad() -> void:
	for device: int in [0, 3]:
		for action: StringName in Controls.STICK:
			var axis: JoyAxis = Controls.STICK[action][0]
			_stick(device, axis, Controls.STICK[action][1])
			var strength: float = Input.get_action_strength(action)
			_stick(device, axis, 0.0)
			var hint: String = "%s no controle %d" % [action, device]
			assert_float(strength).override_failure_message(hint).is_equal(1.0)
			assert_bool(Input.is_action_pressed(action)).is_false()
