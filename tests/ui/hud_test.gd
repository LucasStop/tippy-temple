extends GdUnitTestSuite

## T03 e T04 sobre um templo de verdade, com a rede e a sala de mentira.

const FAKE_MAIN: GDScript = preload("res://tests/ui/fake_main.gd")

var _main: FAKE_MAIN
var _ui: Interface
var _arena: Arena
var _hud: HudScreen


func before_test() -> void:
	Controls.register()
	_main = auto_free(FAKE_MAIN.new())
	add_child(_main)
	_main.view = auto_free(PixelView.new())
	add_child(_main.view)
	_arena = Arena.new([1, 2, 3])
	_main.view.world.add_child(_arena)
	_main.sound = TempleSound.new(_arena)
	_arena.add_child(_main.sound)
	_main.sound.set_process(false)
	_main.arena = _arena
	_main.lobby.put(1, "", 0, true, true)
	_main.lobby.put(2, "Bruno", 1, true, true)
	_main.lobby.put(3, "Lia", 2, true, true)
	_main.lobby.capacity = 3
	_ui = auto_free(Interface.new(_main, false))
	_ui.gold_reader = func() -> int: return 900
	add_child(_ui)
	_main.round_started.emit(1)
	_hud = _ui.screen as HudScreen
	await get_tree().process_frame


func after_test() -> void:
	Options.current.captions = true
	PlayerInput.blocked = false
	LastDevice.last_used = InputDevice.Kind.KEYBOARD


func test_the_hud_shows_the_delivery_and_leaves_the_controls_free() -> void:
	_arena.items[1].state = Cargo.State.DELIVERED
	_arena.gold = 50
	_hud._process(0.0)
	assert_array(_hud.relics.args).contains_exactly([1, Arena.relics_in(_arena.balance)])
	assert_array(_hud.gold.args).contains_exactly([50])
	assert_bool(PlayerInput.blocked).is_false()


func test_the_level_shows_the_low_side_as_the_camera_sees_it() -> void:
	# A inclinação aponta para +X. O ponto baixo do disco, projetado pela câmera,
	# tem de cair do mesmo lado que a seta, em qualquer giro.
	_arena.tilt = Vector2(10, 0)
	for turn: int in 8:
		_main.view.turns = turn
		_main.view._aim()
		_hud._process(0.0)
		var center: Vector2 = _main.view.on_screen(Vector3.ZERO)
		var low: Vector2 = _main.view.on_screen(Vector3(9, 0, 0)) - center
		assert_float(low.normalized().dot(_hud.level.lean.normalized())).is_greater(0.7)


func test_each_danger_has_its_word_and_warning() -> void:
	assert_str(_hud.level.title.key).is_equal("HUD_SAFE")
	assert_int(_hud.notices.size()).is_equal(0)
	_main.sound.danger = Danger.Level.SLIPPING
	_hud._process(0.0)
	assert_str(_hud.level.title.key).is_equal("HUD_SLIPPING")
	assert_array(_hud.notices.keys()).contains_exactly([&"slip"])
	_main.sound.danger = Danger.Level.TIPPING
	_hud._process(0.0)
	assert_str(_hud.level.title.key).is_equal("HUD_TIPPING")
	assert_array(_hud.notices.keys()).contains_exactly([&"tip"])
	# O som zera o perigo com o resultado; o templo ainda está caindo na tela.
	_arena.result = MatchRules.Result.DEFEAT
	_main.sound.danger = Danger.Level.SAFE
	_hud._process(0.0)
	assert_str(_hud.level.title.key).is_equal("HUD_TIPPING")


func test_the_level_panel_is_only_as_tall_as_what_it_shows() -> void:
	await get_tree().process_frame
	assert_float(_hud.level.size.y).is_equal_approx(_hud.level.get_combined_minimum_size().y, 1.0)


func test_warnings_stay_below_the_panels_at_the_top() -> void:
	_main.code = "K7M2Q"
	_main.lobby.capacity = 4
	_main.sound.danger = Danger.Level.SLIPPING
	for scale: float in [1.0, 1.25, 1.5]:
		_ui._root.theme = Interface.theme_for(scale)
		for _frame: int in 3:
			await get_tree().process_frame
		assert_bool(_hud.vacancy.visible).is_true()
		var top: float = _hud.notices[&"slip"].get_global_rect().position.y
		assert_float(top).is_greater(_hud.score.get_global_rect().end.y)
		assert_float(top).is_greater(_hud.vacancy.get_global_rect().end.y)


func test_captions_obey_the_option_and_go_away() -> void:
	Options.current.captions = false
	_main.sound.captioned.emit(&"HUD_C_CREAK")
	assert_bool(_hud.caption.visible).is_false()
	Options.current.captions = true
	_main.sound.captioned.emit(&"HUD_C_CREAK")
	assert_bool(_hud.caption.visible).is_true()
	assert_str(_hud.caption_text.key).is_equal("HUD_C_CREAK")
	_hud._process(HudScreen.CAPTION_SECONDS + 0.1)
	assert_bool(_hud.caption.visible).is_false()


func test_who_fell_sees_the_countdown_to_the_bridge() -> void:
	var me: Player = _arena.player_with(1)
	me.pos = Vector3(14, -3, 6)
	me.fallen_for = 0.5
	_hud._process(0.0)
	var wait: int = ceili(_arena.balance.respawn_after - 0.5)
	assert_array(_hud.notices[&"fell"].label.args).contains_exactly([wait])
	me.pos = Vector3.ZERO
	_hud._process(0.0)
	assert_bool(_hud.notices.has(&"fell")).is_false()


func test_who_leaves_is_named_even_after_leaving_the_room_list() -> void:
	_main.lobby.members.remove_at(1)
	_hud._process(0.0)
	_arena.remove_player(2)
	_hud._process(0.0)
	assert_array(_hud.notices[&"left2"].label.args).contains_exactly(["Bruno"])
	_hud._process(HudScreen.LEFT_SECONDS + 0.1)
	assert_bool(_hud.notices.has(&"left2")).is_false()


func test_only_a_room_with_a_free_seat_shows_the_code() -> void:
	_main.code = "K7P2QX"
	_hud._process(0.0)
	assert_bool(_hud.vacancy.visible).is_false()
	_main.lobby.members.remove_at(2)
	_hud._process(0.0)
	assert_bool(_hud.vacancy.visible).is_true()
	assert_array(_hud.code.args).contains_exactly(["K7P2QX"])


func test_a_marked_spot_gets_a_pin_a_name_and_a_caption() -> void:
	_main.pings.spots[2] = Vector3(3, 0, 1)
	_main.pings.pinged.emit(2)
	_hud._process(0.0)
	assert_array(_hud.notices[&"ping2"].label.args).contains_exactly(["Bruno"])
	assert_str(_hud.caption_text.key).is_equal("HUD_C_PING")
	var shown: Vector2 = _hud.pins[2].get_global_transform_with_canvas().origin
	var wanted: Vector2 = _main.view.on_screen(_arena.frame(Vector3(3, 0, 1)).origin)
	assert_vector(shown).is_equal_approx(wanted, Vector2.ONE)
	_main.pings.spots.clear()
	_hud._process(0.0)
	assert_int(_hud.pins.size()).is_equal(0)


func test_pause_holds_only_my_controls_and_options_return_to_it() -> void:
	_press(&"pause")
	assert_str(_ui.dialog.title.key).is_equal("HUD_PAUSED")
	assert_bool(PlayerInput.blocked).is_true()
	assert_bool(get_tree().paused).is_false()
	_ui.go(&"options", {"from": &"hud", "from_data": {"paused": true}})
	(_ui.screen as OptionsScreen).leave()
	assert_str(_ui.screen_id).is_equal(&"hud")
	assert_str(_ui.dialog.title.key).is_equal("HUD_PAUSED")
	_press(&"pause")
	assert_object(_ui.dialog).is_null()
	assert_bool(PlayerInput.blocked).is_false()


func test_leaving_asks_first_and_says_what_happens_to_the_others() -> void:
	LeaveDialog.open(_ui)
	assert_str(_ui.dialog.body.key).is_equal("HUD_LEAVE_HOST")
	assert_int(_main.menus_opened).is_equal(0)
	_ui.close_dialog()
	_main.lobby.my_id = 2
	LeaveDialog.open(_ui)
	assert_str(_ui.dialog.body.key).is_equal("HUD_LEAVE_GUEST")
	_button("HUD_LEAVE_MATCH").pressed.emit()
	assert_int(_main.menus_opened).is_equal(1)
	assert_str(_ui.screen_id).is_equal(&"menu")


func test_the_victory_screen_counts_down_and_the_next_match_closes_it() -> void:
	_arena.result = MatchRules.Result.VICTORY
	_main.round_ended.emit(MatchRules.Result.VICTORY, 350)
	assert_str(_ui.screen_id).is_equal(&"result")
	var screen: ResultScreen = _ui.screen
	assert_str(screen.title.key).is_equal("END_VICTORY")
	assert_array(screen.countdown.args).contains_exactly([5])
	screen._process(3.5)
	assert_array(screen.countdown.args).contains_exactly([2])
	_main.round_started.emit(2)
	assert_str(_ui.screen_id).is_equal(&"hud")


func test_the_defeat_waits_for_the_temple_to_flip() -> void:
	_arena.result = MatchRules.Result.DEFEAT
	_main.round_ended.emit(MatchRules.Result.DEFEAT, 0)
	assert_str(_ui.screen_id).is_equal(&"hud")
	await get_tree().create_timer(Interface.FLIP_SECONDS + 0.1).timeout
	assert_str(_ui.screen_id).is_equal(&"result")
	assert_str((_ui.screen as ResultScreen).title.key).is_equal("END_DEFEAT")


func test_the_defeat_does_not_open_over_the_menu_or_the_next_match() -> void:
	_main.round_ended.emit(MatchRules.Result.DEFEAT, 0)
	_main.round_started.emit(2)
	await get_tree().create_timer(Interface.FLIP_SECONDS + 0.1).timeout
	assert_str(_ui.screen_id).is_equal(&"hud")


func test_the_defeat_of_a_match_already_left_does_not_open() -> void:
	_main.round_ended.emit(MatchRules.Result.DEFEAT, 0)
	_ui.go(&"join")
	_arena.free()
	_main.arena = null
	await get_tree().create_timer(Interface.FLIP_SECONDS + 0.1).timeout
	assert_str(_ui.screen_id).is_equal(&"join")


func test_a_closed_hud_no_longer_listens() -> void:
	var closed: HudScreen = _hud
	_ui.go(&"options", {"from": &"hud"})
	assert_bool(closed.is_inside_tree()).is_false()
	_main.pings.pinged.emit(2)
	_main.sound.captioned.emit(&"HUD_C_CREAK")
	assert_int(closed.notices.size()).is_equal(0)
	assert_bool(closed.caption.visible).is_false()


## Sem nada para focar no HUD, a direção é do jogo: é ela que aponta no controle.
func test_directions_reach_the_game_during_the_match() -> void:
	var probe: Probe = auto_free(Probe.new())
	add_child(probe)
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_DPAD_UP
	event.pressed = true
	get_viewport().push_input(event)
	assert_array(probe.heard).contains_exactly([event])


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	(_ui.screen as HudScreen)._unhandled_input(event)


func _button(key: String) -> Button:
	for button: Node in _ui.dialog.find_children("*", "Button", true, false):
		if (button as Button).text == key:
			return button
	return null


class Probe:
	extends Node
	var heard: Array[InputEvent] = []

	func _unhandled_input(event: InputEvent) -> void:
		heard.append(event)
