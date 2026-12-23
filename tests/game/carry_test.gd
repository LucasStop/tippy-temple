extends GdUnitTestSuite

## US-03 e US-17.

const DT: float = 1.0 / 30.0
const LARGE: int = 0
const RIGHT_SMALL: int = 1
const STATUE: int = 3
const CROWN: int = 5

var _arena: Arena
var _player: Player


func before_test() -> void:
	_arena = auto_free(Arena.new([1, 2]))
	add_child(_arena)
	_player = _arena.players[0]


func _tick() -> void:
	for player: Player in _arena.players:
		player.simulate(DT)
		player.note_act()
	_arena.step(DT)


func _hold(pressed: bool) -> void:
	_player.input.act = pressed
	_tick()


func _tap() -> void:
	_hold(true)
	_hold(false)


func _stand_at(item: int, away: Vector3) -> void:
	_player.pos = _arena.items[item].pos + away


func test_relic_adds_its_weight_and_slows_the_carrier() -> void:
	_stand_at(LARGE, Vector3(1, 0, 0))
	_tap()
	assert_int(_arena.items[LARGE].holder).is_equal(1)
	var from: float = _player.pos.x
	_player.input.move = Vector2(1, 0)
	_tick()
	assert_float(_player.pos.x - from).is_equal_approx(2.0 * DT, 0.001)
	assert_vector(_arena.items[LARGE].pos).is_equal(_player.pos)


func test_the_crown_is_the_medium_relic() -> void:
	var crown: Item = _arena.items[CROWN]
	_stand_at(CROWN, Vector3(1, 0, 0))
	_tap()
	assert_int(crown.holder).is_equal(1)
	assert_float(crown.cargo.weight(_arena.balance)).is_equal(1.5)
	var from: float = _player.pos.x
	_player.input.move = Vector2(1, 0)
	_tick()
	assert_float(_player.pos.x - from).is_equal_approx(3.5 * DT, 0.001)
	_player.input.move = Vector2.ZERO
	_arena.items[RIGHT_SMALL].pos = _player.pos
	_tap()
	assert_int(crown.state).is_equal(Cargo.State.LOOSE)
	assert_float(crown.cargo.weight(_arena.balance)).is_equal(1.5)
	crown.pos = Vector3(10.5, 0, 0)
	_tick()
	assert_int(crown.state).is_equal(Cargo.State.DELIVERED)
	assert_int(_arena.gold).is_equal(150)


func test_only_one_relic_at_a_time() -> void:
	_arena.items[LARGE].pos = _arena.items[RIGHT_SMALL].pos
	_stand_at(LARGE, Vector3.ZERO)
	_tap()
	_tap()
	_tap()
	var held: int = 0
	for item: Item in _arena.items:
		held += 1 if item.holder == 1 else 0
	assert_int(held).is_equal(1)


func test_second_tap_drops_the_relic_on_the_floor() -> void:
	_stand_at(RIGHT_SMALL, Vector3(1, 0, 0))
	_tap()
	_player.pos.y = 0.8
	_tap()
	assert_int(_arena.items[RIGHT_SMALL].state).is_equal(Cargo.State.LOOSE)
	assert_float(_arena.items[RIGHT_SMALL].pos.y).is_equal(0.0)


func test_relic_out_of_reach_stays() -> void:
	_stand_at(RIGHT_SMALL, Vector3(1.7, 0, 0))
	_tap()
	assert_object(_arena.held_by(1)).is_null()


func test_two_players_never_hold_the_same_relic() -> void:
	_stand_at(LARGE, Vector3(1, 0, 0))
	_arena.players[1].pos = _player.pos
	_arena.players[1].input.act = true
	_hold(true)
	assert_object(_arena.held_by(1)).is_not_null()
	assert_object(_arena.held_by(2)).is_null()


func test_statue_moves_only_while_the_key_is_held() -> void:
	var statue: Item = _arena.items[STATUE]
	var start: Vector3 = statue.pos
	_stand_at(STATUE, Vector3(0, 0, 1.2))
	_player.input.move = Vector2(0, -1)
	_hold(false)
	assert_vector(statue.pos).is_equal(start)
	_hold(true)
	_hold(true)
	assert_float(statue.pos.z).is_less(start.z)
	_player.input.move = Vector2(0, 1)
	var pushed: float = statue.pos.z
	_hold(true)
	assert_float(statue.pos.z).is_greater(pushed)
	_hold(false)
	var left: Vector3 = statue.pos
	_hold(false)
	assert_vector(statue.pos).is_equal(left)


func test_statue_slips_from_the_hand_above_the_slip_angle() -> void:
	var statue: Item = _arena.items[STATUE]
	_stand_at(STATUE, Vector3(0, 0, 1.2))
	_player.input.crouch = true
	_hold(true)
	assert_int(statue.holder).is_equal(1)
	_arena.tilt = Vector2(0, _arena.slip() + 3.0)
	var before: float = statue.pos.z
	_hold(true)
	assert_int(statue.holder).is_equal(0)
	assert_float(statue.pos.z).is_greater(before)


func test_relic_carried_through_the_door_is_delivered() -> void:
	var relic: Item = _arena.items[RIGHT_SMALL]
	_stand_at(RIGHT_SMALL, Vector3.ZERO)
	_tap()
	_player.pos = Vector3(9.9, 0, 0)
	_player.input.move = Vector2(1, 0)
	_tick()
	_tick()
	assert_int(relic.state).is_equal(Cargo.State.DELIVERED)
	assert_int(_arena.load_of(1)).is_equal(Balance.Kind.NONE)


func test_a_repeated_network_step_does_not_repeat_the_tap() -> void:
	_stand_at(RIGHT_SMALL, Vector3(1, 0, 0))
	_player.input.act = true
	_player._rollback_tick(DT, 1, true)
	_player._rollback_tick(DT, 1, false)
	assert_int(_player.acts.size()).is_equal(1)
