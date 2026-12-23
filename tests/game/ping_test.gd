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


func test_a_pixel_of_the_bridge_leads_to_the_bridge_on_any_side() -> void:
	var on_bridge: Vector3 = Vector3(12.5, 0, 0.5)
	for turn: int in 8:
		_main.view.turns = turn
		_main.view._aim()
		var found: Vector3 = _main.view.floor_at(_main.view.on_screen(on_bridge), _main.arena)
		assert_float(found.distance_to(on_bridge)).is_less(0.2)


## O clique passa pela interface inteira, até por cima de um aviso.
func test_a_real_click_points_even_over_a_warning() -> void:
	_main.ui.go(&"hud")
	_main.sound.danger = Danger.Level.TIPPING
	_main.sound.set_process(false)
	var hud: HudScreen = _main.ui.screen
	hud._process(0.0)
	for frame: int in 3:
		await get_tree().process_frame
	var warning: Rect2 = hud.notices[&"tip"].get_global_rect()
	for at: Vector2 in [hud.get_viewport_rect().size / 2.0, warning.get_center()]:
		_main.pings.clear()
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_MIDDLE
		click.pressed = true
		click.position = hud.get_canvas_transform() * at
		click.global_position = click.position
		get_viewport().push_input(click)
		assert_bool(_main.pings.spots.has(1)).is_true()


func test_who_left_leaves_no_mark_behind() -> void:
	_main.pings._show(2, SPOT)
	_main.arena.remove_player(2)
	_main.pings._process(0.0)
	assert_bool(_main.pings.spots.has(2)).is_false()
	_main.pings._show(2, SPOT)
	assert_bool(_main.pings.spots.has(2)).is_false()


func test_marks_reuse_the_warmed_material() -> void:
	var first: MeshInstance3D = auto_free(Pings._ring(Pings.COLORS[0]))
	var second: MeshInstance3D = auto_free(Pings._ring(Pings.COLORS[0]))
	assert_object(first.mesh).is_same(second.mesh)
