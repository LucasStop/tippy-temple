extends GdUnitTestSuite

## US-04: vitória, fuga e derrota com o ouro certo.

const DT: float = 1.0 / 30.0
const DISC: Walker.Place = Walker.Place.DISC
const BRIDGE: Walker.Place = Walker.Place.BRIDGE
const FALLEN: Walker.Place = Walker.Place.FALLEN

var _b: Balance = Balance.new()


func _run(
	m: MatchRules, seconds: float, angle: float, places: Dictionary[int, Walker.Place]
) -> void:
	for i: int in roundi(seconds / DT):
		m.step(DT, angle, places)


func test_waiting_on_the_bridge_before_entering_does_not_end() -> void:
	var m: MatchRules = MatchRules.new(_b)
	_run(m, 10.0, 0.0, {1: BRIDGE, 2: BRIDGE})
	assert_int(m.result).is_equal(MatchRules.Result.NONE)
	_run(m, 1.0, 0.0, {1: DISC, 2: BRIDGE})
	_run(m, 10.0, 0.0, {1: BRIDGE, 2: BRIDGE})
	assert_int(m.result).is_equal(MatchRules.Result.NONE)


func test_victory_pays_everything_after_three_seconds_together() -> void:
	var m: MatchRules = MatchRules.new(_b)
	_run(m, 1.0, 0.0, {1: DISC, 2: DISC})
	m.deliver(Balance.Kind.SMALL)
	m.deliver(Balance.Kind.LARGE)
	_run(m, 2.9, 0.0, {1: BRIDGE, 2: BRIDGE})
	assert_int(m.result).is_equal(MatchRules.Result.NONE)
	_run(m, 0.2, 0.0, {1: BRIDGE, 2: BRIDGE})
	assert_int(m.result).is_equal(MatchRules.Result.VICTORY)
	assert_int(m.payout()).is_equal(350)


func test_leaving_the_bridge_restarts_the_count() -> void:
	var m: MatchRules = MatchRules.new(_b)
	_run(m, 1.0, 0.0, {1: DISC, 2: DISC})
	_run(m, 2.0, 0.0, {1: BRIDGE, 2: BRIDGE})
	_run(m, 0.1, 0.0, {1: BRIDGE, 2: DISC})
	_run(m, 2.0, 0.0, {1: BRIDGE, 2: BRIDGE})
	assert_int(m.result).is_equal(MatchRules.Result.NONE)


func test_fallen_player_is_not_out() -> void:
	var m: MatchRules = MatchRules.new(_b)
	_run(m, 1.0, 0.0, {1: DISC, 2: DISC})
	_run(m, 7.0, 0.0, {1: BRIDGE, 2: FALLEN})
	assert_int(m.result).is_equal(MatchRules.Result.NONE)


func test_leaving_without_relics_is_an_escape_worth_nothing() -> void:
	var m: MatchRules = MatchRules.new(_b)
	_run(m, 1.0, 0.0, {1: DISC, 2: DISC})
	_run(m, 3.1, 0.0, {1: BRIDGE, 2: BRIDGE})
	assert_int(m.result).is_equal(MatchRules.Result.ESCAPE)
	assert_int(m.payout()).is_equal(0)


func test_temple_flips_after_one_and_a_half_seconds_in_a_row() -> void:
	var m: MatchRules = MatchRules.new(_b)
	m.deliver(Balance.Kind.SMALL)
	m.deliver(Balance.Kind.LARGE)
	_run(m, 1.4, 26.0, {1: DISC})
	_run(m, 0.1, 20.0, {1: DISC})
	_run(m, 1.4, 26.0, {1: DISC})
	assert_int(m.result).is_equal(MatchRules.Result.NONE)
	_run(m, 0.2, 26.0, {1: DISC})
	assert_int(m.result).is_equal(MatchRules.Result.DEFEAT)
	assert_int(m.payout()).is_equal(175)


func test_half_gold_rounds_down_and_nothing_changes_after_the_end() -> void:
	var b: Balance = Balance.new()
	b.gold = {Balance.Kind.SMALL: 101}
	var m: MatchRules = MatchRules.new(b)
	m.deliver(Balance.Kind.SMALL)
	m.abandon()
	assert_int(m.result).is_equal(MatchRules.Result.DEFEAT)
	assert_int(m.payout()).is_equal(50)
	m.deliver(Balance.Kind.SMALL)
	assert_int(m.payout()).is_equal(50)


func test_disconnected_player_stops_counting() -> void:
	var m: MatchRules = MatchRules.new(_b)
	_run(m, 1.0, 0.0, {1: DISC, 2: BRIDGE})
	_run(m, 3.1, 0.0, {1: BRIDGE})
	assert_int(m.result).is_equal(MatchRules.Result.ESCAPE)


func test_empty_match_never_ends_by_itself() -> void:
	var m: MatchRules = MatchRules.new(_b)
	_run(m, 5.0, 0.0, {})
	assert_int(m.result).is_equal(MatchRules.Result.NONE)
