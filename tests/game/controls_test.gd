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


func _press(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.ctrl_pressed = code == KEY_CTRL
	return event


func _pad_press(button: JoyButton) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = 3
	event.button_index = button
	return event


func test_pointing_and_pausing_have_the_gdd_inputs() -> void:
	assert_array(Controls.codes_of(&"point", false)).contains_exactly(
		["key:%d" % KEY_F, "mouse:%d" % MOUSE_BUTTON_MIDDLE]
	)
	assert_int(Controls.BUTTONS[&"point"]).is_equal(JOY_BUTTON_DPAD_UP)
	assert_array(Controls.codes_of(&"pause", false)).contains_exactly(["key:%d" % KEY_ESCAPE])
	assert_int(Controls.BUTTONS[&"pause"]).is_equal(JOY_BUTTON_START)


func test_rebinding_one_side_keeps_the_other_and_reset_restores() -> void:
	assert_str(Controls.rebind(&"left", _press(KEY_J))).is_empty()
	assert_array(Controls.codes_of(&"left", false)).contains_exactly(["key:%d" % KEY_J])
	_stick(0, JOY_AXIS_LEFT_X, -1.0)
	assert_bool(Input.is_action_pressed(&"left")).is_true()
	_stick(0, JOY_AXIS_LEFT_X, 0.0)
	Controls.rebind(&"jump", _pad_press(JOY_BUTTON_Y))
	assert_array(Controls.codes_of(&"jump", true)).contains_exactly(["button:%d" % JOY_BUTTON_Y])
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_SPACE])
	for action: StringName in [&"left", &"jump"]:
		Controls.reset(action)
		for pad: bool in [false, true]:
			assert_array(Controls.codes_of(action, pad)).is_equal(
				Array(Controls.default_codes(action, pad))
			)


func test_a_taken_input_is_reported_and_only_swapped_on_request() -> void:
	assert_str(Controls.rebind(&"jump", _press(KEY_CTRL))).is_equal("crouch")
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_SPACE])
	assert_str(Controls.rebind(&"jump", _press(KEY_F), true)).is_empty()
	# O apontador tinha outra entrada, então fica só com ela.
	assert_array(Controls.codes_of(&"point", false)).contains_exactly(
		["mouse:%d" % MOUSE_BUTTON_MIDDLE]
	)
	Controls.rebind(&"jump", _pad_press(JOY_BUTTON_X), true)
	assert_array(Controls.codes_of(&"act", true)).contains_exactly(["button:%d" % JOY_BUTTON_A])
	for action: StringName in [&"jump", &"point", &"act"]:
		Controls.reset(action)


## O padrão volta mesmo que outra ação o esteja usando, sem deixar tecla repetida.
func test_resetting_one_action_also_resets_whoever_holds_its_default() -> void:
	Controls.rebind(&"jump", _press(KEY_E), true)
	Controls.reset(&"jump")
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_SPACE])
	assert_array(Controls.codes_of(&"act", false)).contains_exactly(["key:%d" % KEY_E])
	# Apontar tem duas entradas padrão, aqui cada uma com um dono.
	var middle: InputEventMouseButton = InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	Controls.rebind(&"point", _press(KEY_J))
	Controls.rebind(&"jump", _press(KEY_F))
	Controls.rebind(&"crouch", middle)
	Controls.reset(&"point")
	for action: StringName in [&"point", &"jump", &"crouch"]:
		assert_array(Controls.codes_of(action, false)).override_failure_message(action).is_equal(
			Array(Controls.default_codes(action, false))
		)


func test_rebinding_releases_the_held_action() -> void:
	var event: InputEventKey = _press(KEY_SPACE)
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	assert_bool(Input.is_action_pressed(&"jump")).is_true()
	Controls.rebind(&"jump", _press(KEY_J))
	var held: bool = Input.is_action_pressed(&"jump")
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	Controls.reset(&"jump")
	assert_bool(held).is_false()


func test_only_keys_the_engine_knows_are_accepted() -> void:
	var codes: Array[String] = []
	for action: StringName in Controls.KEYS:
		codes.append_array(Controls.default_codes(action, false))
	for key: Key in [KEY_SHIFT, KEY_UP, KEY_F1, KEY_KP_0, KEY_META, KEY_SEMICOLON, KEY_SECTION]:
		codes.append("key:%d" % key)
	for code: String in codes:
		assert_object(Controls.event_of(code)).override_failure_message(code).is_not_null()
	var bad: Array[String] = ["key:5", "key:999999999", "key:99999999999999999999", "key:-1"]
	for key: int in [KEY_UNKNOWN, KEY_SPECIAL, KEY_E | KEY_MASK_CTRL]:
		bad.append("key:%d" % key)
	for code: String in bad:
		assert_object(Controls.event_of(code)).override_failure_message(code).is_null()
	assert_str(Controls.rebind(&"jump", _press(KEY_SPECIAL))).is_empty()
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_SPACE])


## Andar não tem botão para dar em troca: o pulo ficaria sem nenhum.
func test_a_swap_never_leaves_an_action_without_input() -> void:
	assert_str(Controls.rebind(&"left", _pad_press(JOY_BUTTON_A), true)).is_equal("jump")
	assert_array(Controls.codes_of(&"jump", true)).contains_exactly(["button:%d" % JOY_BUTTON_A])
	assert_array(Controls.codes_of(&"left", true)).is_empty()
