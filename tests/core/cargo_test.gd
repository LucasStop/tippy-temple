extends GdUnitTestSuite

const DT: float = 1.0 / 30.0

var _b: Balance = Balance.new()


func _run(c: Cargo, seconds: float, tilt: Vector2) -> void:
	for i: int in roundi(seconds / DT):
		c.step(DT, tilt, 18.0, _b)


func test_loose_cargo_stays_below_the_slip_angle_and_slides_above() -> void:
	for kind: Balance.Kind in [Balance.Kind.SMALL, Balance.Kind.STATUE]:
		var c: Cargo = Cargo.new(kind, Vector3.ZERO)
		_run(c, 2.0, Vector2(17.9, 0))
		assert_float(c.pos.x).is_equal(0.0)
		_run(c, 1.0, Vector2(20, 0))
		assert_float(c.pos.x).is_greater(0.5)


func test_cargo_that_slides_off_the_disc_is_lost() -> void:
	var c: Cargo = Cargo.new(Balance.Kind.SMALL, Vector3(0, 0, 9))
	_run(c, 3.0, Vector2(0, 24))
	assert_int(c.state).is_equal(Cargo.State.LOST)
	assert_float(c.weight(_b)).is_equal(0.0)


func test_relic_that_slides_through_the_door_counts_and_statue_does_not() -> void:
	var relic: Cargo = Cargo.new(Balance.Kind.SMALL, Vector3(9, 0, 0))
	_run(relic, 3.0, Vector2(24, 0))
	assert_int(relic.state).is_equal(Cargo.State.DELIVERED)
	var statue: Cargo = Cargo.new(Balance.Kind.STATUE, Vector3(9, 0, 0))
	_run(statue, 3.0, Vector2(24, 0))
	assert_int(statue.state).is_equal(Cargo.State.LOST)


func test_reach_picks_the_nearest_loose_item() -> void:
	var far: Cargo = Cargo.new(Balance.Kind.SMALL, Vector3(1.4, 0, 0))
	var near: Cargo = Cargo.new(Balance.Kind.LARGE, Vector3(0, 0, 1))
	var held: Cargo = Cargo.new(Balance.Kind.SMALL, Vector3(0.1, 0, 0))
	held.state = Cargo.State.HELD
	var all: Array[Cargo] = [far, near, held]
	assert_object(Cargo.nearest(all, Vector3.ZERO, _b)).is_same(near)
	assert_object(Cargo.nearest(all, Vector3(-5, 0, 0), _b)).is_null()


func test_relic_sliding_sideways_through_the_door_is_delivered() -> void:
	var b: Balance = Balance.new()
	var relic: Cargo = Cargo.new(Balance.Kind.SMALL, Vector3(9.88, 0, 1.48))
	relic.step(1.0 / 60.0, Vector2(15, 15), 18.0, b)
	assert_int(relic.state).is_equal(Cargo.State.DELIVERED)
