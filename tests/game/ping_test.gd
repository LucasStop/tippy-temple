extends GdUnitTestSuite

## US-16: apontar um lugar. Quem confere é o anfitrião.

const SPOT: Vector3 = Vector3(3, 0, 1)

var _real: String = Options.path
var _main: Main


func before() -> void:
	Options.path = create_temp_dir("ping") + "/options.cfg"


func after() -> void:
	NetworkTime.stop()
	Options.path = _real


func before_test() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	_main = scene_runner(path).scene() as Main
	_main.start_round([1, 2], 1)


func after_test() -> void:
	PlayerInput.blocked = false
	_main.leave()


func test_the_mark_follows_the_floor_and_goes_away() -> void:
	_main.pings.point(SPOT)
	assert_vector(_main.pings.spots[1]).is_equal(SPOT)
	_main.arena.tilt = Vector2(10, 0)
	_main.pings._process(0.1)
	var ring: Node3D = _main.pings._rings[1]
	assert_float(ring.position.distance_to(_main.arena.frame(SPOT).origin)).is_less(0.1)
	_main.pings._process(_main.arena.balance.ping_seconds)
	assert_bool(_main.pings.spots.is_empty()).is_true()


func test_the_host_refuses_strangers_haste_and_places_that_do_not_exist() -> void:
	var pings: Pings = _main.pings
	pings._accept(9, SPOT)
	pings._accept(2, Vector3(NAN, 0, 0))
	pings._accept(2, Vector3(INF, 0, 0))
	pings._accept(2, Vector3(500, 0, 0))
	assert_bool(pings.spots.is_empty()).is_true()
	pings._accept(2, SPOT)
	pings._accept(2, -SPOT)
	assert_vector(pings.spots[2]).is_equal(SPOT)
	pings._next_at[2] = 0
	pings._accept(2, -SPOT)
	assert_vector(pings.spots[2]).is_equal(-SPOT)
	pings.clear()
	_main.arena.result = MatchRules.Result.VICTORY
	pings._accept(2, SPOT)
	assert_bool(pings.spots.is_empty()).is_true()


func test_a_new_round_starts_without_marks() -> void:
	_main.pings.point(SPOT)
	_main.start_round([1, 2], 2)
	assert_bool(_main.pings.spots.is_empty()).is_true()


func test_the_pixel_of_a_spot_leads_back_to_it_on_any_side_and_tilt() -> void:
	for turn: int in 8:
		_main.view.turns = turn
		_main.view._aim()
		_main.arena.tilt = Vector2(8, -6)
		var pixel: Vector2 = _main.view.on_screen(_main.arena.frame(SPOT).origin)
		var found: Vector3 = _main.view.floor_at(pixel, _main.arena)
		assert_float(found.distance_to(SPOT)).is_less(0.2)
	var far: Vector3 = _main.view.floor_at(Vector2(-900, -900), _main.arena)
	assert_int(Walker.place_at(far, _main.arena.balance)).is_not_equal(Walker.Place.FALLEN)


func test_the_controller_points_ahead_of_who_plays() -> void:
	var me: Player = _main.arena.player_with(1)
	me.pos = Vector3.ZERO
	me.avatar.rotation.y = 0.0
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	for known: InputEvent in InputMap.action_get_events(&"point"):
		if known is InputEventJoypadButton:
			event.button_index = known.button_index
	event.pressed = true
	PlayerInput.blocked = true
	_main.pings._unhandled_input(event)
	assert_bool(_main.pings.spots.is_empty()).is_true()
	PlayerInput.blocked = false
	_main.pings._unhandled_input(event)
	assert_vector(_main.pings.spots[1]).is_equal_approx(Vector3(0, 0, -3), Vector3.ONE * 0.01)
