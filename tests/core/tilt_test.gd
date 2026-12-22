extends GdUnitTestSuite

## US-01: a inclinação bate com a tabela do GDD, com folga de 0,5 grau.

const DOOR: Vector2 = Vector2(10, 0)

var _b: Balance = Balance.new()


## Monta o templo da primeira versão. Cada corpo é (x, z, peso).
func _temple(large: Vector2, right: Vector2, statue_x: float) -> Array[Vector3]:
	return [
		Vector3(large.x, large.y, 2),
		Vector3(right.x, right.y, 1),
		Vector3(-5, -6, 1),
		Vector3(statue_x if statue_x < 0.0 else 3.0, 0, 2),
		Vector3(statue_x if statue_x < 0.0 else -3.0, 0, 2),
	]


func _angle(bodies: Array[Vector3], players: Array[Vector2]) -> float:
	for p: Vector2 in players:
		bodies.append(Vector3(p.x, p.y, 1))
	return Tilt.target(bodies, 2, _b).length()


func test_design_table() -> void:
	var large: Vector2 = Vector2(0, 6)
	var right: Vector2 = Vector2(5, -6)
	assert_float(_angle(_temple(large, right, 0), [])).is_equal_approx(0.0, 0.5)
	assert_float(_angle(_temple(large, right, 0), [DOOR, DOOR])).is_equal_approx(16.0, 0.5)
	assert_float(_angle(_temple(large, DOOR, 0), [DOOR, Vector2(-9, -4)])).is_equal_approx(5.0, 0.5)
	assert_float(_angle(_temple(DOOR, right, 0), [DOOR, Vector2(-8, 6)])).is_equal_approx(18.0, 0.5)
	assert_float(_angle(_temple(DOOR, right, 0), [DOOR, DOOR])).is_equal_approx(33.0, 0.5)
	assert_float(_angle(_temple(DOOR, right, -5), [DOOR, Vector2(0, 9)])).is_equal_approx(8.0, 0.5)
	assert_float(_angle(_temple(DOOR, right, -8), [DOOR, Vector2(0, 9)])).is_equal_approx(3.0, 0.5)


func test_after_delivery_the_counterweight_pulls_back() -> void:
	for row: Vector2 in [Vector2(-5, 16), Vector2(-8, 26)]:
		var bodies: Array[Vector3] = _temple(Vector2.ZERO, Vector2(5, -6), row.x)
		bodies[0].z = 0.0
		assert_float(_angle(bodies, [Vector2(0, 9)])).is_equal_approx(row.y, 0.5)


func test_low_side_goes_down() -> void:
	var basis: Basis = Tilt.basis_of(Vector2(10, 0))
	assert_float((basis * Vector3(5, 0, 0)).y).is_less(0.0)
	assert_float((basis * Vector3(-5, 0, 0)).y).is_greater(0.0)
	basis = Tilt.basis_of(Vector2(0, 10))
	assert_float((basis * Vector3(0, 0, 5)).y).is_equal_approx(-5.0 * sin(deg_to_rad(10.0)), 0.001)
	assert_that(Tilt.basis_of(Vector2.ZERO)).is_equal(Basis.IDENTITY)


func test_speed_is_limited() -> void:
	var t: Vector2 = Tilt.step(Vector2.ZERO, Vector2(30, 0), 0.5, _b)
	assert_float(t.length()).is_equal_approx(6.0, 0.001)


func test_crossing_the_door_never_jumps_on_screen() -> void:
	var b: Balance = Balance.new()
	for angle: float in [8.0, 25.0]:
		var tilt: Vector2 = Vector2(angle, 0)
		var last: Vector3 = Tilt.frame(Vector3(9, 0, 1), tilt, b).origin
		for i: int in 40:
			var now: Vector3 = Tilt.frame(Vector3(9 + i * 5.0 / 30.0, 0, 1), tilt, b).origin
			assert_float(now.distance_to(last)).is_less(0.5)
			last = now
		assert_vector(last).is_equal(Vector3(9 + 39 * 5.0 / 30.0, 0, 1))
