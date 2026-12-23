extends GdUnitTestSuite

## US-11: os ícones seguem o último aparelho usado.

var _device: InputDevice
var _seen: Array[int] = []


func before_test() -> void:
	_seen.clear()
	_device = auto_free(InputDevice.new())
	_device.changed.connect(func(kind: InputDevice.Kind) -> void: _seen.append(kind))


func _button(device: int, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = device
	event.pressed = pressed
	_device._input(event)


func _stick(value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = UsbPad.DEVICE
	event.axis_value = value
	_device._input(event)


func _key() -> void:
	var event: InputEventKey = InputEventKey.new()
	event.pressed = true
	_device._input(event)


func test_only_real_use_changes_the_device_and_it_is_told_once() -> void:
	_stick(0.3)
	_button(UsbPad.DEVICE, false)
	_device._input(InputEventMouseMotion.new())
	assert_int(_device.last_used).is_equal(InputDevice.Kind.KEYBOARD)
	_stick(-0.9)
	_button(UsbPad.DEVICE, true)
	_key()
	assert_array(_seen).contains_exactly([InputDevice.Kind.XBOX, InputDevice.Kind.KEYBOARD])


func test_the_family_comes_from_the_vendor_or_the_name() -> void:
	assert_int(InputDevice.kind_of(0, 0x054c, "Wireless Controller")).is_equal(
		InputDevice.Kind.PLAYSTATION
	)
	var names: Dictionary[String, InputDevice.Kind] = {
		"XInput Gamepad": InputDevice.Kind.XBOX,
		"PS5 Controller": InputDevice.Kind.PLAYSTATION,
		"Nintendo Switch Pro Controller": InputDevice.Kind.SWITCH,
		"USB Gamepad": InputDevice.Kind.GENERIC,
	}
	for joy_name: String in names:
		assert_int(InputDevice.kind_of(0, 0, joy_name)).override_failure_message(joy_name).is_equal(
			names[joy_name]
		)
	assert_int(InputDevice.kind_of(UsbPad.DEVICE, 0, "")).is_equal(InputDevice.Kind.XBOX)


func test_the_autoload_hears_the_input() -> void:
	LastDevice.last_used = InputDevice.Kind.KEYBOARD
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = UsbPad.DEVICE
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	assert_int(LastDevice.last_used).is_equal(InputDevice.Kind.XBOX)
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	LastDevice.last_used = InputDevice.Kind.KEYBOARD
