extends GdUnitTestSuite

## Movimento em coordenadas do disco. DT é o passo da rede (30 por segundo).

const DT: float = 1.0 / 30.0

var _b: Balance = Balance.new()


func _run(w: Walker, seconds: float, tilt: Vector2 = Vector2.ZERO, slip: float = 18.0) -> void:
	for i: int in roundi(seconds / DT):
		w.step(DT, tilt, slip, _b)


func test_walks_at_the_speed_of_the_load() -> void:
	var w: Walker = Walker.new(Vector3.ZERO)
	w.move = Vector2(1, 0)
	_run(w, 1.0)
	assert_float(w.pos.x).is_equal_approx(5.0, 0.01)
	w = Walker.new(Vector3.ZERO)
	w.move = Vector2(0, 1)
	w.load_kind = Balance.Kind.LARGE
	_run(w, 1.0)
	assert_float(w.pos.z).is_equal_approx(2.0, 0.01)


func test_oversized_or_broken_input_gives_no_advantage() -> void:
	var w: Walker = Walker.new(Vector3.ZERO)
	w.move = Vector2(100, 0)
	_run(w, 1.0)
	assert_float(w.pos.x).is_equal_approx(5.0, 0.01)
	w.move = Vector2(NAN, INF)
	_run(w, 0.1)
	assert_bool(w.pos.is_finite()).is_true()


func test_jump_reaches_the_design_height_and_lands() -> void:
	var w: Walker = Walker.new(Vector3.ZERO)
	var top: float = 0.0
	w.jump = true
	for i: int in 40:
		w.step(DT, Vector2.ZERO, 18.0, _b)
		w.jump = false
		top = maxf(top, w.pos.y)
	assert_float(top).is_equal_approx(1.2, 0.05)
	assert_float(w.pos.y).is_equal(0.0)


func test_slides_above_the_slip_angle_unless_crouched_and_still() -> void:
	var w: Walker = Walker.new(Vector3.ZERO)
	_run(w, 1.0, Vector2(17, 0))
	assert_float(w.pos.x).is_equal(0.0)
	_run(w, 1.0, Vector2(20, 0))
	assert_float(w.pos.x).is_greater(0.5)
	w = Walker.new(Vector3.ZERO)
	w.crouch = true
	_run(w, 1.0, Vector2(24, 0))
	assert_float(w.pos.x).is_equal(0.0)
	w.move = Vector2(0, 1)
	_run(w, 0.5, Vector2(24, 0))
	assert_float(w.pos.x).is_greater(0.1)


func test_jumping_does_not_dodge_the_slide() -> void:
	var w: Walker = Walker.new(Vector3.ZERO)
	w.jump = true
	_run(w, 1.0, Vector2(20, 0))
	assert_float(w.pos.x).is_greater(0.5)


func test_door_leads_to_the_bridge_and_back() -> void:
	var w: Walker = Walker.new(Vector3(9, 0, 0))
	assert_int(w.place(_b)).is_equal(Walker.Place.DISC)
	w.move = Vector2(1, 0)
	_run(w, 1.0, Vector2(16, 0))
	assert_int(w.place(_b)).is_equal(Walker.Place.BRIDGE)
	assert_float(w.pos.y).is_equal(0.0)
	w.move = Vector2(1, 1)
	_run(w, 5.0, Vector2(24, 0))
	assert_int(w.place(_b)).is_equal(Walker.Place.BRIDGE)
	w.move = Vector2(-1, 0)
	_run(w, 2.0)
	assert_int(w.place(_b)).is_equal(Walker.Place.DISC)


func test_falls_outside_the_door_and_returns_after_eight_seconds() -> void:
	var w: Walker = Walker.new(Vector3(0, 0, 9.5))
	w.move = Vector2(0, 1)
	_run(w, 1.0)
	assert_int(w.place(_b)).is_equal(Walker.Place.FALLEN)
	w.move = Vector2(0, -1)
	_run(w, 6.5)
	assert_int(w.place(_b)).is_equal(Walker.Place.FALLEN)
	w.move = Vector2.ZERO
	_run(w, 1.0)
	assert_int(w.place(_b)).is_equal(Walker.Place.BRIDGE)
	assert_float(w.pos.y).is_equal(0.0)


func test_sixty_seconds_at_the_limit_never_goes_through_the_floor() -> void:
	var w: Walker = Walker.new(Vector3.ZERO)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 1800:
		# Puxa de volta ao centro para continuar sobre o disco.
		var home: Vector2 = -Vector2(w.pos.x, w.pos.z) / 5.0
		w.move = home + Vector2.from_angle(rng.randf() * TAU) * 0.3
		w.jump = i % 20 == 0
		w.step(DT, Vector2.from_angle(i * 0.01) * 25.0, 18.0, _b)
		assert_float(w.pos.y).is_greater_equal(0.0)
		assert_int(w.place(_b)).is_equal(Walker.Place.DISC)


func test_jumping_past_the_edge_cannot_be_steered_back() -> void:
	var b: Balance = Balance.new()
	var w: Walker = Walker.new(Vector3(0, 0, 9.5))
	w.move = Vector2(0, 1)
	w.jump = true
	while w.place(b) == Walker.Place.DISC:
		w.step(1.0 / 30.0, Vector2.ZERO, 18.0, b)
	assert_float(w.pos.y).is_greater(0.0)
	w.jump = false
	w.move = Vector2(0, -1)
	for i: int in 60:
		w.step(1.0 / 30.0, Vector2.ZERO, 18.0, b)
		assert_int(w.place(b)).is_equal(Walker.Place.FALLEN)


func test_sliding_sideways_through_the_door_reaches_the_bridge() -> void:
	var b: Balance = Balance.new()
	var w: Walker = Walker.new(Vector3(9.85, 0, 1.48))
	w.move = Vector2(1, 0)
	w.step(1.0 / 60.0, Vector2(15, 15), 18.0, b)
	assert_int(w.place(b)).is_equal(Walker.Place.BRIDGE)
