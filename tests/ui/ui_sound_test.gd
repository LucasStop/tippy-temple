extends GdUnitTestSuite

const FAKE_MAIN: GDScript = preload("res://tests/ui/fake_main.gd")

var _ui: Interface
var _sound: UiSound


func before_test() -> void:
	var main: Node = auto_free(FAKE_MAIN.new())
	add_child(main)
	_ui = auto_free(Interface.new(main, true))
	_ui.gold_reader = func() -> int: return 0
	add_child(_ui)
	_sound = _ui.find_children("*", "UiSound", true, false)[0]
	await get_tree().process_frame
	await get_tree().process_frame


func test_opening_a_screen_does_not_sound_like_a_move() -> void:
	assert_str(_sound.last).is_empty()


func test_moving_choosing_going_back_and_errors_sound_different() -> void:
	await _key(KEY_DOWN)
	assert_str(_sound.last).is_equal(&"move")
	await _key(KEY_ENTER)
	assert_str(_ui.screen_id).is_equal(&"join")
	assert_str(_sound.last).is_equal(&"confirm")
	await _key(KEY_ESCAPE)
	assert_str(_sound.last).is_equal(&"back")
	_ui.show_fall(Interface.Fall.DROPPED)
	assert_str(_sound.last).is_equal(&"error")


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
