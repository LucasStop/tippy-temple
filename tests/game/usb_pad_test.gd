extends GdUnitTestSuite

## US-11: controle do protocolo do Xbox 360 no Mac, a partir dos bytes do USB.

const A: int = 0x1000
const LB: int = 0x0100

var pad: UsbPad


func before_test() -> void:
	Controls.register()
	pad = auto_free(UsbPad.new())


func after_test() -> void:
	_send(PackedByteArray())


func _report(buttons: int, x: int = 0, y: int = 0) -> PackedByteArray:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(UsbPad.REPORT_SIZE)
	bytes[1] = UsbPad.REPORT_SIZE
	bytes.encode_u16(2, buttons)
	bytes.encode_s16(6, x)
	bytes.encode_s16(8, y)
	return bytes


func _send(report: PackedByteArray) -> void:
	pad.apply(report)
	Input.flush_buffered_events()


func test_buttons_reach_the_game_actions() -> void:
	var masks: Dictionary[int, StringName] = {
		A: &"jump", 0x2000: &"crouch", 0x4000: &"act", LB: &"turn_left", 0x0200: &"turn_right"
	}
	for mask: int in masks:
		_send(_report(mask))
		for action: StringName in masks.values():
			var hint: String = "%s com 0x%04x" % [action, mask]
			assert_bool(Input.is_action_pressed(action)).override_failure_message(hint).is_equal(
				action == masks[mask]
			)


func test_stick_up_walks_up() -> void:
	_send(_report(0, 0, 32767))
	assert_float(Input.get_action_strength(&"up")).is_equal(1.0)
	assert_float(Input.get_action_strength(&"down")).is_equal(0.0)


func test_stick_corner_does_not_pass_full_strength() -> void:
	_send(_report(0, -32768, -32768))
	assert_float(Input.get_action_raw_strength(&"left")).is_equal(1.0)
	assert_float(Input.get_action_raw_strength(&"down")).is_equal(1.0)


func test_unplugging_releases_everything() -> void:
	_send(_report(A | LB, 32767, 0))
	assert_bool(Input.is_action_pressed(&"right")).is_true()
	_send(PackedByteArray())
	for action: StringName in [&"jump", &"turn_left", &"right"]:
		assert_bool(Input.is_action_pressed(action)).override_failure_message(action).is_false()


func test_right_stick_triggers_and_every_button_become_events() -> void:
	var report: PackedByteArray = _report(0xF7FF)
	report[4] = 255
	report[5] = 51
	report.encode_s16(10, 32767)
	report.encode_s16(12, 32767)
	_send(report)
	for button: JoyButton in UsbPad.BUTTONS.values():
		(
			assert_bool(Input.is_joy_button_pressed(UsbPad.DEVICE, button))
			. override_failure_message("botão %d" % button)
			. is_true()
		)
	assert_float(Input.get_joy_axis(UsbPad.DEVICE, JOY_AXIS_TRIGGER_LEFT)).is_equal(1.0)
	assert_float(Input.get_joy_axis(UsbPad.DEVICE, JOY_AXIS_TRIGGER_RIGHT)).is_equal_approx(
		0.2, 0.001
	)
	assert_float(Input.get_joy_axis(UsbPad.DEVICE, JOY_AXIS_RIGHT_X)).is_equal(1.0)
	assert_float(Input.get_joy_axis(UsbPad.DEVICE, JOY_AXIS_RIGHT_Y)).is_equal(-1.0)


func test_short_report_counts_as_unplugged() -> void:
	_send(_report(A))
	_send(_report(A).slice(0, 8))
	assert_bool(Input.is_action_pressed(&"jump")).is_false()


## Sem janela o leitor não liga, mas a extensão precisa carregar, ler e soltar o USB.
func test_mac_extension_opens_and_closes() -> void:
	assert_bool(ClassDB.class_exists(UsbPad.READER)).is_equal(OS.get_name() == "macOS")
	if not ClassDB.class_exists(UsbPad.READER):
		return
	var reader: Object = ClassDB.instantiate(UsbPad.READER)
	reader.call(&"start")
	OS.delay_msec(300)
	var report: PackedByteArray = reader.call(&"poll")
	assert_array([0, UsbPad.REPORT_SIZE]).contains([report.size()])
	reader.call(&"stop")
	assert_int(reader.call(&"poll").size()).is_equal(0)
	reader.free()
