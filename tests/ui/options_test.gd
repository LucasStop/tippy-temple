extends GdUnitTestSuite

## US-10 e US-11: a tela de opções (T05), com eventos como os de um aparelho.

const FAKE_MAIN: GDScript = preload("res://tests/ui/fake_main.gd")
const PAD: int = UsbPad.DEVICE
const FILE: String = "user://options_screen_test.cfg"

var _ui: Interface
var _screen: OptionsScreen
var _path: String
var _locale: String


func before_test() -> void:
	_path = Options.path
	_locale = TranslationServer.get_locale()
	Options.path = FILE
	DirAccess.remove_absolute(FILE)
	Options.current.load_file()
	LastDevice.last_used = InputDevice.Kind.KEYBOARD
	var main: Node = auto_free(FAKE_MAIN.new())
	add_child(main)
	_ui = auto_free(Interface.new(main, true))
	_ui.gold_reader = func() -> int: return 0
	add_child(_ui)
	_ui.go(&"options")
	_screen = _ui.screen
	await _frames()


func after_test() -> void:
	DirAccess.remove_absolute(FILE)
	Options.current.load_file()
	Options.path = _path
	TranslationServer.set_locale(_locale)
	LastDevice.last_used = InputDevice.Kind.KEYBOARD


func test_opens_on_sound_with_focus_on_back_and_b_returns_to_the_menu() -> void:
	assert_str(_screen.tabs.value).is_equal("sound")
	assert_object(_focused()).is_same(_screen.back_button)
	await _tap(JOY_BUTTON_B)
	assert_str(_ui.screen_id).is_equal(&"menu")


func test_back_returns_to_whoever_opened_it() -> void:
	_ui.go(&"options", {"from": &"nada"})
	await _key(KEY_ESCAPE)
	assert_object(_ui.screen).is_null()


func test_volume_applies_and_is_saved_at_once() -> void:
	var slider: HSlider = _named(&"volume_music")
	slider.grab_focus()
	await _tap(JOY_BUTTON_DPAD_LEFT)
	assert_float(Options.current.volume_music).is_equal_approx(0.9, 0.001)
	await _key(KEY_LEFT)
	var bus: int = AudioServer.get_bus_index(&"Music")
	assert_float(AudioServer.get_bus_volume_linear(bus)).is_equal_approx(0.8, 0.001)
	assert_float(_saved("volume_music")).is_equal_approx(0.8, 0.001)


func test_every_choice_applies_and_persists() -> void:
	# Com "auto" o idioma marcado é o do sistema: fixa um para o outro ser uma troca.
	Options.current.language = "pt_BR"
	_screen.show_tab("game")
	var picks: Dictionary[StringName, int] = {
		&"language": 1,
		&"text_scale": 2,
		&"reduce_motion": 0,
		&"fullscreen": 0,
		&"toggle_crouch": 1,
		&"toggle_push": 1,
	}
	for option: StringName in picks:
		(_named(option).get_child(picks[option]) as Button).pressed.emit()
	_screen.show_tab("sound")
	(_named(&"captions").get_child(0) as Button).pressed.emit()
	assert_str(TranslationServer.get_locale()).is_equal("en")
	assert_int(_screen.back_button.get_theme_font_size(&"font_size")).is_equal(36)
	Options.current.load_file()
	assert_str(Options.current.language).is_equal("en")
	assert_float(Options.current.text_scale).is_equal(1.5)
	for option: StringName in [
		"reduce_motion", "fullscreen", "toggle_crouch", "toggle_push", "captions"
	]:
		assert_bool(Options.current.get(option)).override_failure_message(option).is_true()


func test_releasing_the_button_that_opened_does_not_choose() -> void:
	_screen.show_tab("keys")
	_screen.keys[&"jump"].grab_focus()
	await _key(KEY_ENTER)
	assert_str(_screen.listening).is_equal(&"jump")
	await _send(_key_event(KEY_ENTER, false))
	assert_str(_screen.listening).is_equal(&"jump")
	await _key(KEY_J)
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_J])
	assert_str(_screen.keys[&"jump"].text).is_equal("J")


func test_while_listening_for_a_key_the_pad_does_not_choose_or_navigate() -> void:
	_screen.show_tab("keys")
	var row: Button = _screen.keys[&"jump"]
	row.grab_focus()
	_screen.listen(&"jump")
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	await _stick(1.0)
	await _stick(0.0)
	assert_object(_focused()).is_same(row)
	assert_str(_screen.listening).is_equal(&"jump")
	await _key(KEY_ESCAPE)
	assert_str(_screen.listening).is_empty()
	assert_str(_ui.screen_id).is_equal(&"options")


func test_opening_with_a_listens_for_a_button_and_releasing_a_does_not_choose() -> void:
	_screen.show_tab("keys")
	_use_pad()
	var row: Button = _screen.keys[&"jump"]
	row.grab_focus()
	await _tap(JOY_BUTTON_A)
	assert_str(_screen.listening).is_equal(&"jump")
	await _stick(1.0)
	await _stick(0.0)
	assert_object(_focused()).is_same(row)
	assert_str(row.text).is_equal("OPT_LISTENING_PAD")
	await _tap(JOY_BUTTON_Y)
	assert_array(Controls.codes_of(&"jump", true)).contains_exactly(["button:3"])


func test_arrow_keys_can_be_bound_and_a_held_one_does_not_move_focus() -> void:
	_screen.show_tab("keys")
	var row: Button = _screen.keys[&"up"]
	row.grab_focus()
	row.pressed.emit()
	await _send(_key_event(KEY_DOWN, true))
	var echo: InputEventKey = _key_event(KEY_DOWN, true)
	echo.echo = true
	await _send(echo)
	await _send(_key_event(KEY_DOWN, false))
	assert_object(_focused()).is_same(row)
	assert_array(Controls.codes_of(&"up", false)).contains_exactly(["key:%d" % KEY_DOWN])


func test_escape_cancels_and_a_mouse_button_can_be_bound() -> void:
	_screen.show_tab("keys")
	_screen.listen(&"point")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	await _send(click)
	assert_array(Controls.codes_of(&"point", false)).contains_exactly(["mouse:2"])
	_screen.listen(&"point")
	await _key(KEY_ESCAPE)
	assert_array(Controls.codes_of(&"point", false)).contains_exactly(["mouse:2"])


func test_conflict_swaps_both_or_cancels() -> void:
	_screen.show_tab("keys")
	_screen.listen(&"jump")
	await _key(KEY_E)
	assert_str(_screen.conflict).is_equal(&"act")
	assert_str(_screen.keys[&"jump"].text).is_equal("E")
	assert_str(_screen.notice.label.key).is_equal("OPT_CONFLICT")
	assert_bool(_screen.swap_button.visible and not _screen.restore_button.visible).is_true()
	await _key(KEY_ESCAPE)
	assert_str(_screen.conflict).is_empty()
	assert_str(_screen.keys[&"jump"].text).is_equal("INPUT_SPACE")
	_screen.listen(&"jump")
	await _key(KEY_E)
	_screen.swap_button.pressed.emit()
	assert_str(_screen.keys[&"jump"].text).is_equal("E")
	assert_str(_screen.keys[&"act"].text).is_equal("INPUT_SPACE")
	Options.current.load_file()
	assert_array(Controls.codes_of(&"act", false)).contains_exactly(["key:%d" % KEY_SPACE])


func test_pad_rows_bind_buttons_including_b_and_start_cancels() -> void:
	_screen.show_tab("keys")
	await _tap(JOY_BUTTON_DPAD_UP)
	assert_bool(_screen.keys[&"up"].is_visible_in_tree()).is_false()
	_screen.listen(&"jump")
	await _tap(JOY_BUTTON_START)
	assert_str(_screen.listening).is_empty()
	assert_array(Controls.codes_of(&"jump", true)).contains_exactly(["button:0"])
	_screen.listen(&"jump")
	await _key(KEY_J)
	assert_str(_screen.listening).is_equal(&"jump")
	await _tap(JOY_BUTTON_B)
	assert_str(_screen.conflict).is_equal(&"crouch")
	assert_str((_screen.keys[&"jump"].get_child(0) as Prompt).icon).is_equal("xbox_b")
	_screen.swap_conflict()
	assert_array(Controls.codes_of(&"jump", true)).contains_exactly(["button:1"])
	assert_array(Controls.codes_of(&"crouch", true)).contains_exactly(["button:0"])
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_SPACE])


func test_restore_only_touches_the_side_on_screen() -> void:
	Controls.assign(&"jump", false, ["key:%d" % KEY_J])
	Controls.assign(&"jump", true, ["button:3"])
	_screen.show_tab("keys")
	_screen.restore_button.pressed.emit()
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_SPACE])
	assert_array(Controls.codes_of(&"jump", true)).contains_exactly(["button:3"])
	assert_str(_screen.notice.label.key).is_equal("OPT_RESTORED")


func test_cancel_of_key_listening_accepts_b() -> void:
	_screen.show_tab("keys")
	_screen.listen(&"jump")
	await _tap(JOY_BUTTON_B)
	assert_str(_screen.listening).is_empty()
	assert_str(_ui.screen_id).is_equal(&"options")


func test_scroll_fits_the_screen_at_the_largest_text() -> void:
	Options.current.text_scale = 1.5
	Options.current.apply()
	_screen.show_tab("keys")
	await _frames()
	await _frames()
	var panel: Control = _screen.back_button.get_parent().get_parent().get_parent()
	assert_float(panel.size.y).is_less_equal(_screen.size.y - 96.0 + 1.0)


func test_focus_leaves_a_walking_row_when_the_pad_takes_over() -> void:
	_screen.show_tab("keys")
	_screen.keys[&"up"].grab_focus()
	_use_pad()
	assert_object(_focused()).is_same(_screen.keys[&"jump"])
	# Com um conflito de andar aberto, também.
	LastDevice.last_used = InputDevice.Kind.KEYBOARD
	_screen.listen(&"up")
	await _key(KEY_E)
	await _use_pad()
	_screen.swap_button.pressed.emit()
	assert_object(_focused()).is_same(_screen.back_button)


func test_back_button_leaves_even_with_a_conflict() -> void:
	_screen.show_tab("keys")
	_screen.listen(&"jump")
	await _key(KEY_E)
	_screen.back_button.pressed.emit()
	assert_str(_ui.screen_id).is_equal(&"menu")


func test_everything_is_reachable_with_the_keyboard_and_with_the_pad() -> void:
	for pad: bool in [false, true]:
		if pad:
			_use_pad()
		for tab: String in ["sound", "game", "keys"]:
			_screen.show_tab(tab)
			await _assert_all_reachable(pad, "%s controle=%s" % [tab, pad])
	_screen.show_tab("keys")
	_screen.listen(&"jump")
	await _tap(JOY_BUTTON_X)
	assert_bool(_screen.swap_button.visible).is_true()
	await _assert_all_reachable(true, "conflito")


func test_from_the_menu_to_a_new_key_with_events_only() -> void:
	_ui.go(&"menu")
	await _frames()
	await _walk_to(func(button: Button) -> bool: return button.text == "MENU_OPEN_OPTIONS")
	await _key(KEY_ENTER)
	_screen = _ui.screen
	await _frames()
	await _walk_to(func(button: Button) -> bool: return button.text == "OPT_TAB_KEYS")
	await _key(KEY_ENTER)
	await _frames()
	await _walk_to(func(button: Button) -> bool: return button == _screen.keys[&"jump"])
	await _key(KEY_ENTER)
	await _key(KEY_J)
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_J])


## Busca em largura pelas quatro direções, com eventos, a partir do foco atual.
func _explore(pad: bool) -> Dictionary[Control, Array]:
	await _frames()
	var paths: Dictionary[Control, Array] = {_focused(): []}
	var queue: Array[Control] = [_focused()]
	while not queue.is_empty():
		var from: Control = queue.pop_front()
		for direction: int in 4:
			# No controle deslizante esquerda e direita mudam o valor.
			if from is Slider and direction >= 2:
				continue
			from.grab_focus()
			await _step(pad, direction)
			var to: Control = _focused()
			if not paths.has(to):
				paths[to] = paths[from] + [direction]
				queue.append(to)
	return paths


func _step(pad: bool, direction: int) -> void:
	if pad:
		await _tap((JOY_BUTTON_DPAD_UP + direction) as JoyButton)
	else:
		await _key([KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT][direction])


func _assert_all_reachable(pad: bool, where: String) -> void:
	_screen.back_button.grab_focus()
	var reached: Dictionary[Control, Array] = await _explore(pad)
	for found: Node in _screen.find_children("*", "Control", true, false):
		var control: Control = found
		if control.focus_mode != Control.FOCUS_ALL or not control.is_visible_in_tree():
			continue
		if control is ScrollBar:
			continue
		var shown: String = control.text if control is Button else str(control.name)
		assert_bool(reached.has(control)).override_failure_message(where + ": " + shown).is_true()


## Vai até o botão só com as setas, a partir de onde o foco está.
func _walk_to(wanted: Callable) -> void:
	var start: Control = _focused()
	var paths: Dictionary[Control, Array] = await _explore(false)
	for target: Control in paths:
		if target is Button and wanted.call(target):
			start.grab_focus()
			for direction: int in paths[target]:
				await _step(false, direction)
			assert_object(_focused()).is_same(target)
			return
	fail("sem caminho até o botão")


func _use_pad() -> void:
	LastDevice.last_used = InputDevice.Kind.XBOX
	LastDevice.changed.emit(InputDevice.Kind.XBOX)


func _named(option: StringName) -> Control:
	return _screen.find_child(option, true, false)


func _saved(option: String) -> Variant:
	var file: ConfigFile = ConfigFile.new()
	file.load(FILE)
	return file.get_value(Options.SECTION, option)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _tap(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.device = PAD
		event.button_index = button
		event.pressed = pressed
		await _send(event)


func _stick(value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = PAD
	event.axis = JOY_AXIS_LEFT_Y
	event.axis_value = value
	await _send(event)


func _key_event(code: Key, pressed: bool) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	return event


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		await _send(_key_event(code, pressed))
