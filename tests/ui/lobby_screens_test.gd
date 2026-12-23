# gdlint: disable=max-public-methods
extends GdUnitTestSuite

## Criar, entrar e a sala de espera (T02), com o dublê no lugar da `Main`.

const FAKE_MAIN: GDScript = preload("res://tests/ui/fake_main.gd")
const PAD: int = UsbPad.DEVICE

var _main: FAKE_MAIN
var _ui: Interface
var _locale: String
var _nickname: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	_nickname = Options.current.nickname
	TranslationServer.set_locale("pt_BR")
	_main = auto_free(FAKE_MAIN.new())
	add_child(_main)
	_ui = auto_free(Interface.new(_main, true))
	_ui.gold_reader = func() -> int: return 0
	add_child(_ui)


func after_test() -> void:
	LastDevice.last_used = InputDevice.Kind.KEYBOARD
	TranslationServer.set_locale(_locale)
	Options.current.nickname = _nickname


func test_create_waits_and_the_room_opens_the_lobby() -> void:
	_ui.go(&"create")
	await _frames()
	assert_str(_focused().text).is_equal("MENU_CREATE")
	(_ui.screen as CreateScreen).players.get_child(1).pressed.emit()
	await _tap(JOY_BUTTON_A)
	assert_array(_main.calls).contains_exactly([[&"create_room", 3]])
	assert_bool((_ui.screen as CreateScreen).waiting).is_true()
	assert_str(_focused().text).is_equal("COMMON_CANCEL")
	_main.lobby.capacity = 3
	_main.lobby.put(1, "", 0)
	_main.lobby.changed.emit()
	assert_str(_ui.screen_id).is_equal(&"lobby")


func test_cancel_goes_back_to_the_form_and_back_again_to_the_menu() -> void:
	_ui.go(&"create")
	(_ui.screen as CreateScreen).submit()
	await _tap(JOY_BUTTON_B)
	assert_int(_main.menus_opened).is_equal(1)
	assert_bool((_ui.screen as CreateScreen).waiting).is_false()
	await _tap(JOY_BUTTON_B)
	assert_str(_ui.screen_id).is_equal(&"menu")


func test_typing_works_at_once_and_the_pad_and_esc_leave_the_field() -> void:
	_ui.go(&"join")
	await _frames()
	var join: JoinScreen = _ui.screen
	assert_object(_focused()).is_same(join.field)
	for letter: Key in [KEY_K, KEY_7]:
		await _key(letter, true)
	assert_str(join.field.text).is_equal("K7")
	await _tap(JOY_BUTTON_DPAD_DOWN)
	assert_object(_focused()).is_not_same(join.field)
	join.field.grab_focus()
	await _frames()
	await _key(KEY_ESCAPE)
	assert_str(_ui.screen_id).is_equal(&"menu")


## Quem só tem o controle escolhe as letras na tela.
func test_the_pad_writes_the_code_with_the_letters_on_the_screen() -> void:
	LastDevice.last_used = InputDevice.Kind.XBOX
	_ui.go(&"join")
	await _frames()
	var join: JoinScreen = _ui.screen
	assert_bool(join.letters.visible).is_true()
	await _tap(JOY_BUTTON_A)
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	await _tap(JOY_BUTTON_A)
	assert_str(join.field.text).is_equal("23")
	join.erase_button.pressed.emit()
	assert_str(join.field.text).is_equal("2")
	# O que veio colado com espaço conta só as letras.
	join.field.text = "K7 M2"
	join.field.text_changed.emit(join.field.text)
	join._add_letter("Q")
	assert_str(join.field.text).is_equal("K7M2Q")
	join._set_code("2")
	join.letters.get_child(1).grab_focus()
	for letter: int in 4:
		await _tap(JOY_BUTTON_A)
	assert_object(_focused()).is_same(join.join_button)
	await _tap(JOY_BUTTON_A)
	assert_array(_main.calls).contains_exactly([[&"join_room", "23333"]])


func test_the_letters_follow_the_last_device_used() -> void:
	_ui.go(&"join")
	await _frames()
	var join: JoinScreen = _ui.screen
	assert_bool(join.letters.visible).is_false()
	await _tap(JOY_BUTTON_DPAD_DOWN)
	assert_bool(join.letters.visible).is_true()
	join.letters.get_child(0).grab_focus()
	await _key(KEY_K, true)
	assert_bool(join.letters.visible).is_false()
	assert_object(_focused()).is_same(join.field)
	# Trocar de aparelho no quadro em que a tela fecha não é erro.
	_ui.go(&"menu")
	LastDevice.changed.emit(InputDevice.Kind.XBOX)


func test_enter_sends_the_code_in_capitals_without_spaces() -> void:
	_ui.go(&"join")
	await _frames()
	for letter: Key in [KEY_K, KEY_SPACE, KEY_M]:
		await _key(letter, true)
	await _key(KEY_ENTER)
	assert_array(_main.calls).contains_exactly([[&"join_room", "KM"]])


func test_an_error_stays_in_the_form_with_the_code_and_cleans_the_room() -> void:
	_ui.go(&"join")
	await _frames()
	var join: JoinScreen = _ui.screen
	await _key(KEY_Z, true)
	join.submit()
	_main.failed.emit(EosRoom.Failure.WRONG_CODE)
	_main.ended.emit(Session.Reason.CONNECT_FAILED)
	await _frames()
	assert_str(_ui.screen_id).is_equal(&"join")
	assert_object(_ui.dialog).is_null()
	assert_str(join.error_key).is_equal("ERR_WRONG")
	assert_str(join.field.text).is_equal("Z")
	assert_str(join.field.theme_type_variation).is_equal(&"CodeErrorLineEdit")
	assert_int(_main.menus_opened).is_equal(1)


func test_errors_without_a_failure_have_a_text_too() -> void:
	var expected: Dictionary[Session.Reason, String] = {
		Session.Reason.REFUSED: "ERR_FULL",
		Session.Reason.CONNECT_FAILED: "DLG_CONNECT_TEXT",
	}
	_ui.go(&"join")
	for reason: Session.Reason in expected:
		(_ui.screen as JoinScreen)._ask(&"join_room", "LOCAL")
		_main.ended.emit(reason)
		assert_str((_ui.screen as JoinScreen).error_key).is_equal(expected[reason])


func test_what_takes_out_of_the_room_opens_a_dialog_on_the_menu() -> void:
	for event: Array in [
		[EosRoom.Failure.NO_ADDON, Session.Reason.CONNECT_FAILED, "DLG_ADDON"],
		[EosRoom.Failure.NONE, Session.Reason.HOST_LEFT, "DLG_HOST_LEFT"],
	]:
		_ui.go(&"join")
		(_ui.screen as JoinScreen)._ask(&"join_room", "LOCAL")
		_main.failed.emit(event[0])
		_main.ended.emit(event[1])
		assert_str(_ui.screen_id).is_equal(&"menu")
		assert_str(_ui.dialog.title.key).is_equal(event[2])
		_ui.close_dialog()


func test_host_starts_only_with_two_ready_and_focus_follows() -> void:
	var lobby: LobbyScreen = await _host_lobby()
	assert_bool(lobby.start_button.disabled).is_true()
	assert_object(_focused()).is_same(lobby.copy_button)
	assert_str(lobby.status.key).is_equal("ROOM_NEED_MORE")
	_main.lobby.put(7, "Bruno", 1, false)
	_main.lobby.changed.emit()
	assert_array(_states(lobby)).contains_exactly(
		[PlayerCard.State.READY, PlayerCard.State.JOINING, PlayerCard.State.FREE]
	)
	assert_bool(lobby.start_button.disabled).is_true()
	_main.lobby.find(7).ready = true
	_main.lobby.changed.emit()
	assert_object(_focused()).is_same(lobby.start_button)
	await _tap(JOY_BUTTON_A)
	assert_array(_main.calls).contains([[&"start_match", null]])
	_main.round_started.emit(1)
	assert_str(_ui.screen_id).is_equal(&"hud")


func test_closing_a_room_with_people_in_it_asks_first() -> void:
	var lobby: LobbyScreen = await _host_lobby()
	_main.lobby.put(7, "Bruno", 1)
	lobby.back()
	assert_str(_ui.dialog.title.key).is_equal("ROOM_CLOSE_ASK")
	assert_int(_main.menus_opened).is_equal(0)
	_ui.dialog.back()
	assert_str(_ui.screen_id).is_equal(&"lobby")
	_main.lobby.members.remove_at(1)
	lobby.back()
	assert_int(_main.menus_opened).is_equal(1)


func test_who_drops_stays_as_disconnected_until_the_seat_is_taken() -> void:
	var lobby: LobbyScreen = await _host_lobby()
	_main.lobby.put(7, "Bruno", 1)
	_main.lobby.changed.emit()
	_main.lobby.members.remove_at(1)
	_main.lobby.changed.emit()
	var gone: Array = [PlayerCard.State.READY, PlayerCard.State.GONE, PlayerCard.State.FREE]
	assert_array(_states(lobby)).contains_exactly(gone)
	# A vaga livre vem antes da de quem caiu.
	_main.lobby.put(8, "Caca", 2)
	_main.lobby.changed.emit()
	assert_array(_states(lobby)).contains_exactly(
		[PlayerCard.State.READY, PlayerCard.State.GONE, PlayerCard.State.READY]
	)
	_main.lobby.put(9, "Duda", 3)
	_main.lobby.changed.emit()
	assert_array(_states(lobby)).contains_exactly(
		[PlayerCard.State.READY, PlayerCard.State.READY, PlayerCard.State.READY]
	)


func test_late_guest_sees_the_match_and_no_code() -> void:
	_main.lobby.my_id = 7
	_main.lobby.capacity = 4
	_main.lobby.running = true
	_main.lobby.delivered = 1
	_main.lobby.total = 4
	_main.lobby.put(1, "Lia", 0, true, true)
	_main.lobby.put(7, "Bruno", 1)
	_ui.go(&"lobby")
	await _frames()
	var lobby: LobbyScreen = _ui.screen
	assert_str(lobby.title.key).is_equal("ROOM_RUNNING")
	assert_array(_states(lobby).slice(0, 2)).contains_exactly(
		[PlayerCard.State.PLAYING, PlayerCard.State.WAITING]
	)
	assert_bool(lobby.start_button.visible).is_false()
	assert_bool(lobby.copy_button.is_visible_in_tree()).is_false()
	assert_object(_focused()).is_same(lobby.nickname)


func test_guest_title_uses_the_character_when_the_host_has_no_nickname() -> void:
	_main.lobby.my_id = 7
	_main.lobby.capacity = 2
	_main.lobby.put(1, "", 0)
	_main.lobby.put(7, "Bruno", 1)
	_ui.go(&"lobby")
	var lobby: LobbyScreen = _ui.screen
	assert_str(lobby.title.text).is_equal("Sala de Cartógrafa")
	TranslationServer.set_locale("en")
	await _frames()
	assert_str(lobby.title.text).is_equal("Cartographer's room")


func test_nickname_goes_on_submit_or_on_leaving_the_field_not_per_key() -> void:
	var lobby: LobbyScreen = await _host_lobby()
	lobby.nickname.grab_focus()
	lobby.nickname.text = "Lia"
	lobby.nickname.text_changed.emit("Lia")
	assert_array(_main.calls).is_empty()
	lobby.copy_button.grab_focus()
	assert_array(_main.calls).contains_exactly([[&"set_nickname", "Lia"]])


func test_arrows_reach_the_nickname_type_at_once_and_leave_it() -> void:
	var lobby: LobbyScreen = await _host_lobby()
	await _key(KEY_DOWN)
	assert_object(_focused()).is_same(lobby.nickname)
	await _key(KEY_L, true)
	assert_str(lobby.nickname.text).is_equal("l")
	await _key(KEY_DOWN)
	assert_object(_focused()).is_not_same(lobby.nickname)
	assert_array(_main.calls).contains_exactly([[&"set_nickname", "l"]])
	await _tap(JOY_BUTTON_DPAD_UP)
	assert_object(_focused()).is_same(lobby.nickname)
	await _tap(JOY_BUTTON_DPAD_UP)
	assert_object(_focused()).is_not_same(lobby.nickname)


func test_back_leaves_the_room_for_the_menu() -> void:
	await _host_lobby()
	await _tap(JOY_BUTTON_B)
	assert_int(_main.menus_opened).is_equal(1)
	assert_str(_ui.screen_id).is_equal(&"menu")
	assert_object(_ui.dialog).is_null()


func test_a_room_that_loses_its_code_opens_the_dialog() -> void:
	_main.code = "K7M2Q"
	await _host_lobby()
	await _frames()
	_main.code = ""
	await _frames()
	assert_str(_ui.screen_id).is_equal(&"menu")
	assert_str(_ui.dialog.title.key).is_equal("DLG_DROPPED")


func test_a_filled_nickname_is_continued_at_the_end_while_the_room_changes() -> void:
	Options.current.nickname = "Bruno"
	_host_lobby()
	var screen: LobbyScreen = _ui.screen
	screen.nickname.grab_focus()
	await _frames()
	await _key(KEY_A, true)
	_main.lobby.changed.emit()
	await _frames()
	await _key(KEY_B, true)
	assert_str(screen.nickname.text).is_equal("Brunoab")


func test_a_stick_pushed_up_stops_on_the_nickname() -> void:
	_host_lobby()
	var screen: LobbyScreen = _ui.screen
	_main.lobby.put(2, "Bruno", 1, true, false)
	_main.lobby.changed.emit()
	await _frames()
	screen.start_button.grab_focus()
	await _frames()
	for value: float in [-0.6, -0.8, -1.0]:
		var push: InputEventJoypadMotion = InputEventJoypadMotion.new()
		push.axis = JOY_AXIS_LEFT_Y
		push.axis_value = value
		Input.parse_input_event(push)
		await _frames()
	assert_object(_focused()).is_same(screen.nickname)
	var rest: InputEventJoypadMotion = InputEventJoypadMotion.new()
	rest.axis = JOY_AXIS_LEFT_Y
	Input.parse_input_event(rest)
	await _frames()


func _host_lobby() -> LobbyScreen:
	_main.lobby.capacity = 3
	_main.lobby.put(1, "", 0)
	_ui.go(&"lobby")
	await _frames()
	return _ui.screen


func _states(lobby: LobbyScreen) -> Array:
	return lobby.cards.get_children().map(
		func(card: PlayerCard) -> PlayerCard.State: return card.state
	)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


## A vizinhança de foco depende do tamanho que os containers só dão no quadro seguinte.
func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _tap(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.device = PAD
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _key(code: Key, typed: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		if typed:
			event.unicode = char(code).to_lower().unicode_at(0)
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
