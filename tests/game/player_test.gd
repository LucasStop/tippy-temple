extends GdUnitTestSuite

## US-02. Os passos são chamados direto: o relógio da rede segue o tempo real e
## faria um teste de 60 segundos levar 60 segundos.

const DT: float = 1.0 / 30.0

var _arena: Arena
var _player: Player


func before_test() -> void:
	Controls.register()
	_arena = auto_free(Arena.new([1]))
	add_child(_arena)
	_player = _arena.players[0]


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / DT):
		_player.simulate(DT)
		_arena.step(DT)


func test_walks_from_the_bridge_into_the_temple_and_tilts_it() -> void:
	_player.input.move = Vector2(-1, 0)
	_run(1.2)
	assert_int(_player.place()).is_equal(Walker.Place.DISC)
	assert_float(_arena.tilt.x).is_greater(1.0)


func test_sixty_seconds_on_the_tilting_floor_never_goes_through_it() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 7
	_player.pos = Vector3.ZERO
	for i: int in roundi(60.0 / DT):
		if i % 15 == 0:
			var home: Vector2 = -Vector2(_player.pos.x, _player.pos.z) / 10.0
			_player.input.move = home + Vector2.from_angle(dice.randf() * TAU)
			_player.input.jump = dice.randf() < 0.3
		_run(DT)
		if Vector2(_player.pos.x, _player.pos.z).length() <= _arena.balance.disc_radius:
			assert_float(_player.pos.y).is_greater_equal(0.0)


func test_slides_above_the_slip_angle_unless_crouched() -> void:
	_player.pos = Vector3.ZERO
	_arena.tilt = Vector2(_arena.slip() + 2.0, 0)
	_player.simulate(DT)
	assert_float(_player.pos.x).is_greater(0.0)
	var before: Vector3 = _player.pos
	_player.input.crouch = true
	_player.simulate(DT)
	assert_vector(_player.pos).is_equal(before)


func test_up_is_up_on_screen_at_every_camera_turn() -> void:
	for turn: int in 8:
		var yaw: float = PixelView.yaw_at(turn)
		var walk: Vector2 = PlayerInput.to_disc(Vector2(0, -1), yaw)
		var camera: Basis = Basis(Vector3.UP, yaw)
		assert_float(Vector3(walk.x, 0, walk.y).dot(-camera.z)).is_equal_approx(1.0, 0.001)


func test_a_short_press_of_jump_survives_until_the_next_step() -> void:
	Input.action_press(&"jump")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(&"jump")
	_player.input.gather()
	assert_bool(_player.input.jump).is_true()
	_player.input.gather()
	assert_bool(_player.input.jump).is_false()


func test_image_grows_by_whole_numbers() -> void:
	assert_int(PixelView.zoom_for(Vector2i(1280, 720))).is_equal(2)
	assert_int(PixelView.zoom_for(Vector2i(1920, 1080))).is_equal(3)
	assert_int(PixelView.zoom_for(Vector2i(2560, 1440))).is_equal(4)
	assert_int(PixelView.zoom_for(Vector2i(500, 300))).is_equal(1)
