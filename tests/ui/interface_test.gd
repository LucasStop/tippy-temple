extends GdUnitTestSuite

const FAKE_MAIN: GDScript = preload("res://tests/ui/fake_main.gd")
## O `device` que o `UsbPad` usa: fora da faixa dos controles que a Godot enxerga.
const PAD: int = UsbPad.DEVICE

var _main: FAKE_MAIN
var _ui: Interface
var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	_main = auto_free(FAKE_MAIN.new())
	add_child(_main)
	_ui = auto_free(Interface.new(_main, true))
	_ui.gold_reader = func() -> int: return 1250
	add_child(_ui)
	# A vizinhança de foco depende do tamanho que os containers só dão no quadro seguinte.
	await get_tree().process_frame
	await get_tree().process_frame


func after_test() -> void:
	TranslationServer.set_locale(_locale)
	Options.current.text_scale = 1.0
	Options.current.changed.emit()


func test_menu_opens_with_focus_on_create_room() -> void:
	assert_str(_ui.screen_id).is_equal(&"menu")
	assert_str(_focused().text).is_equal("MENU_CREATE")


func test_without_menu_nothing_is_open() -> void:
	var quiet: Interface = auto_free(Interface.new(_main, false))
	add_child(quiet)
	assert_object(quiet.screen).is_null()


func test_dpad_and_stick_move_focus_and_a_presses() -> void:
	await _tap(JOY_BUTTON_DPAD_DOWN)
	assert_str(_focused().text).is_equal("MENU_JOIN_WITH_CODE")
	await _stick(1.0)
	assert_str(_focused().text).is_equal("MENU_OPEN_OPTIONS")
	await _stick(0.0)
	await _tap(JOY_BUTTON_DPAD_UP)
	var pressed: Array[bool] = [false]
	_focused().pressed.connect(func() -> void: pressed[0] = true)
	await _tap(JOY_BUTTON_A)
	assert_bool(pressed[0]).is_true()


func test_keyboard_moves_focus() -> void:
	await _key(KEY_DOWN)
	assert_str(_focused().text).is_equal("MENU_JOIN_WITH_CODE")


func test_direction_recovers_lost_focus() -> void:
	get_viewport().gui_release_focus()
	await _tap(JOY_BUTTON_DPAD_DOWN)
	assert_str(_focused().text).is_equal("MENU_CREATE")


func test_dialog_traps_focus_and_b_or_esc_close_it() -> void:
	for close: Callable in [_tap.bind(JOY_BUTTON_B), _key.bind(KEY_ESCAPE)]:
		_ui.show_fall(Interface.Fall.REFUSED)
		assert_str(_focused().text).is_equal("DLG_RETRY")
		for index: int in 4:
			await _tap(JOY_BUTTON_DPAD_DOWN)
			assert_bool(_ui.dialog.is_ancestor_of(_focused())).is_true()
		await close.call()
		assert_object(_ui.dialog).is_null()
		assert_str(_focused().text).is_equal("MENU_CREATE")


func test_host_left_mid_match_shows_the_saved_half() -> void:
	_main.arena = FAKE_MAIN.FakeArena.new()
	_main.arena.gold = 100
	_main.ended.emit(Session.Reason.HOST_LEFT)
	await get_tree().process_frame
	assert_int(_main.menus_opened).is_equal(1)
	assert_str(_ui.dialog.body.key).is_equal("DLG_HOST_LEFT_TEXT")
	assert_array(_ui.dialog.body.args).is_equal([50])


func test_host_left_outside_a_match_does_not_mention_gold() -> void:
	_main.ended.emit(Session.Reason.HOST_LEFT)
	assert_str(_ui.dialog.body.key).is_equal("DLG_HOST_LEFT_NO_GOLD_TEXT")


func test_failure_chooses_the_dialog_once() -> void:
	_main.failed.emit(EosRoom.Failure.NO_ADDON)
	_main.ended.emit(Session.Reason.CONNECT_FAILED)
	assert_str(_ui.dialog.body.key).is_equal("DLG_ADDON_TEXT")
	_ui.close_dialog()
	# A falha anterior não vale para a próxima queda.
	_main.ended.emit(Session.Reason.CONNECT_FAILED)
	assert_str(_ui.dialog.title.key).is_equal("DLG_CONNECT")


func test_leaving_or_canceling_shows_nothing() -> void:
	_main.ended.emit(Session.Reason.LEFT)
	_main.failed.emit(EosRoom.Failure.CANCELED)
	_main.ended.emit(Session.Reason.CONNECT_FAILED)
	assert_object(_ui.dialog).is_null()


func test_language_changes_the_screen_at_once() -> void:
	TranslationServer.set_locale("pt_BR")
	var gold: UiLabel = (_ui.screen as MenuScreen).gold
	await get_tree().process_frame
	assert_str(gold.text).is_equal("Ouro guardado: 1250")
	TranslationServer.set_locale("en")
	await get_tree().process_frame
	assert_str(gold.text).is_equal("Saved gold: 1250")


func test_text_scale_grows_only_the_copy_of_the_theme() -> void:
	var button: Button = _focused()
	Options.current.text_scale = 1.5
	Options.current.changed.emit()
	assert_int(button.get_theme_font_size(&"font_size")).is_equal(36)
	assert_int(Interface.theme_for(1.5).get_font_size(&"font_size", &"TitleLabel")).is_equal(72)
	assert_int(Interface.THEME.default_font_size).is_equal(24)
	assert_int(Interface.THEME.get_font_size(&"font_size", &"TitleLabel")).is_equal(48)


func test_scale_follows_the_window() -> void:
	assert_float(Interface.scale_for(Vector2i(1920, 1080))).is_equal(1.0)
	assert_float(Interface.scale_for(Vector2i(1280, 720))).is_equal_approx(0.6667, 0.001)
	assert_float(Interface.scale_for(Vector2i(3024, 1964))).is_equal_approx(1.8185, 0.001)


func test_icons_scale_by_whole_numbers() -> void:
	assert_int(PixelIcon.factor_for(32.0, 1.0)).is_equal(2)
	assert_int(PixelIcon.factor_for(32.0, 0.6667)).is_equal(1)
	assert_int(PixelIcon.factor_for(48.0, 1.8185)).is_equal(5)


func test_fonts_of_the_theme_carry_the_weight() -> void:
	var weight: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	var title: FontVariation = Interface.THEME.get_font(&"font", &"TitleLabel")
	var body: FontVariation = Interface.THEME.default_font
	assert_int(title.variation_opentype[weight]).is_equal(600)
	assert_int(body.variation_opentype[weight]).is_equal(600)


func _focused() -> Button:
	return get_viewport().gui_get_focus_owner()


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


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		await _send(event)


func test_spinner_stands_still_with_reduce_motion() -> void:
	var spinner: Spinner = auto_free(Spinner.new())
	add_child(spinner)
	Options.current.reduce_motion = true
	spinner._process(0.1)
	assert_float(spinner.angle).is_equal(0.0)
	Options.current.reduce_motion = false
	spinner._process(0.1)
	assert_float(spinner.angle).is_greater(0.0)


## Digitar o apelido não gira a câmera nem anda com o personagem.
func test_only_a_clear_screen_or_the_hud_lets_the_game_listen() -> void:
	assert_bool(PlayerInput.blocked).is_true()
	_ui.close()
	assert_bool(PlayerInput.blocked).is_false()
	_ui.show_dialog(UiDialog.new("MENU_TITLE", "MENU_TITLE"))
	assert_bool(PlayerInput.blocked).is_true()
	_ui.close_dialog()
	assert_bool(PlayerInput.blocked).is_false()


func test_host_left_without_any_delivery_does_not_mention_gold() -> void:
	_main.arena = FAKE_MAIN.FakeArena.new()
	_main.ended.emit(Session.Reason.HOST_LEFT)
	assert_str(_ui.dialog.body.key).is_equal("DLG_HOST_LEFT_NO_GOLD_TEXT")
