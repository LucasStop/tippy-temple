extends GdUnitTestSuite

## Som e aviso na tela mudam juntos e não piscam perto do limite.

const SAFE: Danger.Level = Danger.Level.SAFE
const SLIPPING: Danger.Level = Danger.Level.SLIPPING
const TIPPING: Danger.Level = Danger.Level.TIPPING

var _balance: Balance = Balance.new()


func test_the_level_follows_the_two_angles_of_the_rules() -> void:
	assert_int(Danger.next(SAFE, 18.0, 0.0, _balance)).is_equal(SAFE)
	assert_int(Danger.next(SAFE, 18.1, 0.0, _balance)).is_equal(SLIPPING)
	assert_int(Danger.next(SAFE, 25.1, 0.0, _balance)).is_equal(TIPPING)


func test_going_back_needs_some_slack() -> void:
	assert_int(Danger.next(SLIPPING, 17.5, 0.0, _balance)).is_equal(SLIPPING)
	assert_int(Danger.next(SLIPPING, 16.9, 0.0, _balance)).is_equal(SAFE)
	assert_int(Danger.next(TIPPING, 24.5, 0.0, _balance)).is_equal(TIPPING)
	assert_int(Danger.next(TIPPING, 23.9, 0.0, _balance)).is_equal(SLIPPING)


func test_the_same_angle_gets_worse_as_the_pin_gives_way() -> void:
	assert_int(Danger.next(SAFE, 16.0, 0.0, _balance)).is_equal(SAFE)
	assert_int(Danger.next(SAFE, 16.0, 300.0, _balance)).is_equal(TIPPING)


func test_the_pin_cracks_in_four_steps() -> void:
	var stages: Array[int] = []
	for elapsed: float in [0.0, 74.0, 76.0, 151.0, 226.0, 900.0]:
		stages.append(_balance.pin_stage_at(elapsed))
	assert_array(stages).is_equal([0, 0, 1, 2, 3, 3])
