extends GdUnitTestSuite

## Confere os números do GDD, seção 4. Mudou o balanceamento? Mude o GDD junto.


func test_numbers_match_the_design_document() -> void:
	var b: Balance = Balance.new()
	assert_float(b.disc_radius).is_equal(10.0)
	assert_float(b.stiffness_for(2)).is_equal_approx(0.8, 0.001)
	assert_float(b.stiffness_for(4)).is_equal_approx(0.4, 0.001)
	assert_float(b.tilt_speed).is_equal(12.0)
	assert_int(b.gold_of(Balance.Kind.SMALL)).is_equal(100)
	assert_int(b.gold_of(Balance.Kind.MEDIUM)).is_equal(150)
	assert_int(b.gold_of(Balance.Kind.LARGE)).is_equal(250)
	assert_int(b.gold_of(Balance.Kind.STATUE)).is_equal(0)
	assert_float(b.weight_of(Balance.Kind.SMALL)).is_equal(1.0)
	assert_float(b.weight_of(Balance.Kind.MEDIUM)).is_equal(1.5)
	assert_float(b.weight_of(Balance.Kind.LARGE)).is_equal(2.0)
	assert_float(b.weight_of(Balance.Kind.STATUE)).is_equal(2.0)


func test_carried_weight_slows_the_player() -> void:
	var b: Balance = Balance.new()
	assert_float(b.speed_with(Balance.Kind.NONE)).is_equal(5.0)
	assert_float(b.speed_with(Balance.Kind.SMALL)).is_equal(3.5)
	assert_float(b.speed_with(Balance.Kind.MEDIUM)).is_equal(3.5)
	assert_float(b.speed_with(Balance.Kind.LARGE)).is_equal(2.0)
	assert_float(b.speed_with(Balance.Kind.STATUE)).is_equal(2.0)


func test_limit_cracks_down_to_the_minimum() -> void:
	var b: Balance = Balance.new()
	assert_float(b.limit_at(0.0)).is_equal(25.0)
	assert_float(b.limit_at(30.0)).is_equal_approx(24.0, 0.001)
	assert_float(b.limit_at(3600.0)).is_equal(15.0)
	assert_float(b.slip_at(0.0)).is_equal(18.0)
