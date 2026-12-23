extends GdUnitTestSuite

## US-10: alternar em vez de segurar, sem quebrar o toque de pegar e soltar.

const DT: float = 1.0 / 30.0
const LARGE: int = 0
const STATUE: int = 3

var _arena: Arena
var _player: Player


func before_test() -> void:
	Controls.register()
	Options.current.toggle_push = true
	Options.current.toggle_crouch = true
	_arena = auto_free(Arena.new([1, 2]))
	add_child(_arena)
	_player = _arena.players[0]
	# Só o teste lê os comandos; o quadro da engine leria o mesmo toque de novo.
	_player.input.set_process(false)


func after_test() -> void:
	Options.current.toggle_push = false
	Options.current.toggle_crouch = false
	Input.action_release(&"act")
	Input.action_release(&"crouch")


## Um passo da rede, com o que foi apertado desde o anterior.
func _tick() -> void:
	_player.input._process(DT)
	_player.input.gather()
	_player.simulate(DT)
	_player.note_act()
	_arena.step(DT)


## Um toque curto, com folga para o passo desligado do alternar.
func _tap(action: StringName = &"act") -> void:
	# Na mesma quadro o `just_pressed` continuaria valendo no passo seguinte.
	await get_tree().process_frame
	Input.action_press(action)
	_tick()
	Input.action_release(action)
	await get_tree().process_frame
	_tick()
	_tick()


func _stand_at(item: int) -> void:
	_player.pos = _arena.items[item].pos + Vector3(0, 0, 1.2)


func test_a_relic_is_taken_and_dropped_with_one_tap_each() -> void:
	_stand_at(LARGE)
	await _tap()
	assert_int(_arena.items[LARGE].holder).is_equal(1)
	await _tap()
	assert_int(_arena.items[LARGE].holder).is_equal(0)
	await _tap()
	assert_int(_arena.items[LARGE].holder).is_equal(1)


func test_a_statue_stays_held_until_the_second_tap() -> void:
	_stand_at(STATUE)
	await _tap()
	_tick()
	assert_int(_arena.items[STATUE].holder).is_equal(1)
	await _tap()
	assert_int(_arena.items[STATUE].holder).is_equal(0)


func test_a_tap_on_nothing_does_not_swallow_the_next_one() -> void:
	_player.pos = Vector3(-8, 0, 0)
	await _tap()
	_stand_at(LARGE)
	_tick()
	assert_object(_arena.held_by(1)).is_null()
	await _tap()
	assert_int(_arena.items[LARGE].holder).is_equal(1)


func test_a_statue_that_slipped_away_is_taken_with_one_tap() -> void:
	_stand_at(STATUE)
	await _tap()
	_arena.items[STATUE].let_go()
	await _tap()
	assert_int(_arena.items[STATUE].holder).is_equal(1)


## O anfitrião lê o modo do comando de cada um, e não da própria opção.
func test_each_player_keeps_their_own_choice() -> void:
	Options.current.toggle_push = false
	_stand_at(STATUE)
	_player.input.toggle_push = true
	for pressed: bool in [true, false]:
		_player.input.act = pressed
		_player.note_act()
		_arena.step(DT)
	assert_int(_arena.items[STATUE].holder).is_equal(1)
	_player.input.toggle_push = false
	for pressed: bool in [true, false]:
		_player.input.act = pressed
		_player.note_act()
		_arena.step(DT)
	assert_int(_arena.items[STATUE].holder).is_equal(0)


func test_crouch_stays_until_the_second_tap() -> void:
	await _tap(&"crouch")
	assert_bool(_player.input.crouch).is_true()
	await _tap(&"crouch")
	assert_bool(_player.input.crouch).is_false()


func test_turning_the_option_off_goes_back_to_holding() -> void:
	await _tap(&"crouch")
	await _tap()
	Options.current.toggle_push = false
	Options.current.toggle_crouch = false
	_tick()
	assert_bool(_player.input.crouch).is_false()
	assert_bool(_player.input.act).is_false()
