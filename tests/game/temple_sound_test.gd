extends GdUnitTestSuite

## Os sons saem só do estado que a rede entrega, como no convidado: aqui ninguém
## chama `step`.

const DT: float = 1.0 / 60.0
const SMALL: int = 1
const STATUE: int = 3

var _arena: Arena
var _sound: TempleSound
var _captions: Array[StringName] = []


func before_test() -> void:
	_arena = auto_free(Arena.new([1, 2]))
	add_child(_arena)
	_sound = TempleSound.new(_arena)
	_arena.add_child(_sound)
	_sound.set_process(false)
	_captions.clear()
	_sound.captioned.connect(func(text: StringName) -> void: _captions.append(text))
	for player: Player in _arena.players:
		player.pos = Vector3.ZERO
	_sound._process(DT)
	_sound.played.clear()


func _frames(count: int, each: Callable = Callable()) -> void:
	for index: int in count:
		if each.is_valid():
			each.call()
		_sound._process(DT)


func _walk(player: Player, speed: float) -> void:
	player.pos.x += speed * DT


func _count(prefix: String) -> int:
	return (
		_sound.played.filter(func(sound: String) -> bool: return sound.begins_with(prefix)).size()
	)


func test_standing_on_a_level_floor_is_silent() -> void:
	_frames(30)
	assert_array(_sound.played).is_empty()
	assert_float(_sound.loops[&"creak"]).is_equal(0.0)


func test_walking_makes_one_step_per_stride() -> void:
	_frames(60, _walk.bind(_arena.players[1], 5.0))
	assert_int(_count("step_")).is_equal(3)
	assert_int(_count("step_heavy")).is_equal(0)


func test_steps_are_heavy_with_a_load() -> void:
	_arena.items[SMALL].holder = 2
	_arena.items[SMALL].state = Cargo.State.HELD
	_frames(60, _walk.bind(_arena.players[1], 5.0))
	assert_int(_count("step_heavy")).is_equal(3)
	assert_int(_count("pick")).is_equal(1)


func test_the_relic_tells_when_it_is_dropped_and_delivered() -> void:
	var relic: Item = _arena.items[SMALL]
	relic.state = Cargo.State.HELD
	_frames(1)
	relic.state = Cargo.State.LOOSE
	_frames(1)
	relic.state = Cargo.State.DELIVERED
	_frames(2)
	assert_array(_sound.played).is_equal(["pick", "drop", "deliver"])


func test_the_creak_grows_with_the_tilt() -> void:
	_arena.tilt = Vector2(10, 0)
	_frames(60)
	var low: float = _sound.loops[&"creak"]
	_arena.tilt = Vector2(24, 0)
	_frames(60)
	assert_float(low).is_greater(0.0)
	assert_float(_sound.loops[&"creak"]).is_greater(low)


func test_danger_warns_once_with_a_caption() -> void:
	_arena.tilt = Vector2(19, 0)
	_frames(5)
	_arena.tilt = Vector2(17.5, 0)
	_frames(5)
	_arena.tilt = Vector2(19, 0)
	_frames(5)
	assert_int(_count("danger")).is_equal(1)
	assert_array(_captions).is_equal([&"HUD_C_CREAK"])
	assert_int(_sound.danger).is_equal(Danger.Level.SLIPPING)


func test_sliding_scrapes_and_makes_no_steps() -> void:
	_arena.tilt = Vector2(20, 0)
	_frames(60, _walk.bind(_arena.players[1], 3.0))
	assert_float(_sound.loops[&"slide"]).is_equal(1.0)
	assert_int(_count("step_")).is_equal(0)


func test_a_pushed_statue_scrapes_even_when_the_network_repeats_a_position() -> void:
	var statue: Item = _arena.items[STATUE]
	statue.state = Cargo.State.HELD
	var beat: Array[int] = [0]
	_frames(
		60,
		func() -> void:
			beat[0] += 1
			if beat[0] % 2 == 0:
				statue.pos.x -= 2.0 * DT * 2.0
	)
	assert_float(_sound.loops[&"drag"]).is_equal(1.0)
	_frames(60)
	assert_float(_sound.loops[&"drag"]).is_equal(0.0)


func test_falling_sounds_once_and_coming_back_is_not_a_step() -> void:
	var player: Player = _arena.players[1]
	player.pos = Vector3(0, -1, 11)
	_frames(10)
	player.pos = Vector3(13, 0, 0)
	_frames(10)
	assert_array(_sound.played).is_equal(["fall"])


func test_the_pin_and_the_end_are_heard() -> void:
	_arena.elapsed = 80.0
	_frames(3)
	_arena.tilt = Vector2(24, 0)
	_arena.result = MatchRules.Result.DEFEAT
	_frames(60)
	assert_array(_sound.played).is_equal(["crack", "flip"])
	assert_array(_captions).is_equal([&"HUD_C_CRACK", &"HUD_C_FLIP"])
	assert_float(_sound.loops[&"creak"]).is_equal(0.0)


func test_reaching_the_flip_angle_warns_again() -> void:
	_arena.tilt = Vector2(19, 0)
	_frames(3)
	_arena.tilt = Vector2(25.5, 0)
	_frames(3)
	assert_int(_count("danger")).is_equal(2)


func test_a_relic_dropped_on_the_move_does_not_slide_on_a_level_floor() -> void:
	var relic: Item = _arena.items[SMALL]
	relic.state = Cargo.State.HELD
	_frames(10, func() -> void: relic.pos.x -= 5.0 * DT)
	relic.state = Cargo.State.LOOSE
	_frames(3)
	assert_float(_sound.loops[&"slide"]).is_equal(0.0)


func test_jumping_over_the_tilted_floor_does_not_slide() -> void:
	_arena.tilt = Vector2(20, 0)
	_arena.players[1].pos.y = 0.5
	_frames(10, _walk.bind(_arena.players[1], 3.0))
	assert_float(_sound.loops[&"slide"]).is_equal(0.0)


func test_what_falls_alone_is_heard_and_what_falls_with_someone_is_not() -> void:
	_arena.items[STATUE].state = Cargo.State.HELD
	_arena.items[SMALL].state = Cargo.State.HELD
	_frames(1)
	_sound.played.clear()
	_arena.items[STATUE].state = Cargo.State.LOST
	_frames(1)
	assert_array(_sound.played).is_equal(["fall"])
	_arena.players[1].pos = Vector3(0, -1, 11)
	_arena.items[SMALL].state = Cargo.State.LOST
	_frames(1)
	assert_array(_sound.played).is_equal(["fall", "fall"])
