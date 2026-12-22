extends GdUnitTestSuite

## US-05.

const DT: float = 1.0 / 30.0
const SMALL: int = 1
const STATUE: int = 3

var _arena: Arena
var _player: Player


func before_test() -> void:
	InterpolationServer.set_server_enabled(true)
	_arena = Arena.new([1, 2])
	add_child(_arena)
	_player = _arena.players[0]


func after_test() -> void:
	_arena.free()
	InterpolationServer.set_server_enabled(false)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / DT):
		_player.simulate(DT)
		_player.note_act()
		_arena.step(DT)


func _grab(item: int, at: Vector3) -> void:
	_arena.items[item].pos = at
	_player.pos = at
	_player.input.act = true
	_run(DT)
	assert_int(_arena.items[item].holder).is_equal(1)


func _walk_off_the_far_edge() -> void:
	_player.input.move = Vector2(-1, 0)
	_run(0.5)
	assert_int(_player.place()).is_equal(Walker.Place.FALLEN)
	_player.input.move = Vector2.ZERO


func test_comes_back_on_the_bridge_after_eight_seconds() -> void:
	_player.pos = Vector3(-9.9, 0, 0)
	_player.input.move = Vector2(-1, 0)
	_run(DT)
	_player.input.move = Vector2.ZERO
	_run(7.9)
	assert_int(_player.place()).is_equal(Walker.Place.FALLEN)
	_run(0.2)
	assert_int(_player.place()).is_equal(Walker.Place.BRIDGE)
	assert_float(_player.pos.y).is_equal(0.0)


func test_the_relic_is_lost_and_the_player_returns_empty_handed() -> void:
	_grab(SMALL, Vector3(-9.8, 0, 0))
	_player.input.act = false
	_walk_off_the_far_edge()
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.LOST)
	_run(8.1)
	assert_int(_player.place()).is_equal(Walker.Place.BRIDGE)
	assert_int(_arena.load_of(1)).is_equal(Balance.Kind.NONE)


func test_dropping_in_the_air_does_not_save_the_relic() -> void:
	_grab(SMALL, Vector3(-9.98, 0, 0))
	_player.input.act = false
	_run(DT)
	_player.input.move = Vector2(-1, 0)
	_player.input.act = true
	_run(DT)
	assert_int(_player.place()).is_equal(Walker.Place.FALLEN)
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.LOST)


func test_the_statue_stays_when_its_holder_falls() -> void:
	_grab(STATUE, Vector3(-9.8, 0, 0))
	_arena.items[STATUE].grip = Vector3(1.5, 0, 0)
	_walk_off_the_far_edge()
	assert_int(_arena.items[STATUE].holder).is_equal(0)
	assert_int(_arena.items[STATUE].state).is_equal(Cargo.State.LOOSE)


func test_a_fallen_player_weighs_nothing_and_grabs_nothing() -> void:
	_arena.items.map(func(item: Item) -> void: item.state = Cargo.State.LOST)
	_arena.items[SMALL].state = Cargo.State.LOOSE
	_arena.items[SMALL].pos = Vector3(-9.9, 0, 0)
	_player.pos = Vector3(-10.1, -0.1, 0)
	_player.input.act = true
	_run(DT)
	assert_int(_arena.items[SMALL].holder).is_equal(0)
	_arena.items[SMALL].state = Cargo.State.LOST
	_arena.tilt = Vector2.ZERO
	_run(1.0)
	assert_vector(_arena.tilt).is_equal(Vector2.ZERO)


func test_the_return_is_drawn_at_once_instead_of_rising_from_the_abyss() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	InterpolationServer._clear_teleports()
	_player.pos = Vector3(-11, -30, 0)
	_player.skip_smoothing_on_respawn()
	assert_bool(InterpolationServer.is_teleporting(_player)).is_false()
	_player.pos = Vector3(13, 0, 0)
	_player.skip_smoothing_on_respawn()
	assert_bool(InterpolationServer.is_teleporting(_player)).is_true()
