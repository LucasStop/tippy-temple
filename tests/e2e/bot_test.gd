extends GdUnitTestSuite

## O robô e a medida de salto do E2E, sem rede: a partida anda passo a passo.

const Bot: GDScript = preload("res://tests/e2e/bot.gd")
const JumpMeter: GDScript = preload("res://tests/e2e/jump_meter.gd")
const DT: float = 1.0 / 30.0


func before_test() -> void:
	Controls.register()


func after_test() -> void:
	for action: StringName in [&"left", &"right", &"up", &"down", &"act"]:
		Input.action_release(action)


func test_two_bots_win_with_one_small_relic() -> void:
	var arena: Arena = auto_free(Arena.new([1, 2]))
	add_child(arena)
	var rules: MatchRules = MatchRules.new(arena.balance)
	var bots: Array = []
	for player: Player in arena.players:
		var bot: Node = auto_free(Bot.new())
		bot.arena = arena
		bot.me = player.id
		bot.fetch = player.id == 2
		bots.append(bot)
	var meter: RefCounted = JumpMeter.new()
	var delivered: Array[Item] = []
	for _tick: int in roundi(60.0 / DT):
		var places: Dictionary[int, Walker.Place] = {}
		for bot: Node in bots:
			var player: Player = arena.player_with(bot.me)
			bot.think(DT)
			player.input.move = bot.move
			player.input.act = bot.act
			player.simulate(DT)
			player.note_act()
		arena.step(DT)
		meter.sample(arena, DT)
		for player: Player in arena.players:
			places[player.id] = player.place()
		assert_array(places.values()).not_contains([Walker.Place.FALLEN])
		for item: Item in arena.items:
			if item.state == Cargo.State.DELIVERED and not delivered.has(item):
				delivered.append(item)
				rules.deliver(item.cargo.kind)
		rules.step(DT, arena.tilt.length(), places)
		if rules.result != MatchRules.Result.NONE:
			break
	assert_int(rules.result).is_equal(MatchRules.Result.VICTORY)
	assert_int(rules.payout()).is_equal(100)
	assert_array(meter.jumps).is_empty()


func test_bot_presses_actions_that_read_back_as_its_direction() -> void:
	var bot: Node = auto_free(Bot.new())
	for yaw: float in [PixelView.yaw_at(0), PixelView.yaw_at(3)]:
		bot.move = Vector2(-0.6, 0.8)
		bot.press(yaw)
		var read: Vector2 = Input.get_vector(&"left", &"right", &"up", &"down")
		assert_vector(PlayerInput.to_disc(read, yaw)).is_equal_approx(bot.move, Vector2.ONE * 0.01)


func test_meter_accepts_walking_sliding_fall_respawn_and_grab() -> void:
	var meter: RefCounted = JumpMeter.new()
	for frame: int in 30:
		meter.track("walk", Vector3(frame * 13.0 / 60.0, 0, 0), 0, 1.0 / 60.0, 13.0)
	meter.track("fall", Vector3.ZERO, 0, DT, 5.0)
	meter.track("fall", Vector3(0, -20, 0), 0, DT, 5.0)
	meter.track("fall", Vector3(8, -10, 0), 0, DT, 5.0)
	meter.track("fall", Vector3(13, 0, 0), 0, DT, 5.0)
	meter.track("grab", Vector3.ZERO, 0, DT, 5.0)
	meter.track("grab", Vector3(1.5, 0, 0), 1, DT, 5.0)
	assert_array(meter.jumps).is_empty()


## Com o `TickInterpolator` de verdade, um salto de 1 m chega à tela em pedaços.
func test_meter_flags_a_one_meter_jump_after_interpolation() -> void:
	InterpolationServer.set_server_enabled(true)
	var arena: Arena = Arena.new([1])
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	InterpolationServer._clear_teleports()
	var subjects: Array[Node3D] = [arena.players[0], arena.items[1]]
	for subject: Node3D in subjects:
		for frames: int in [2, 4]:
			var walking: RefCounted = _watch(arena, subject, frames, 5.0 * DT)
			assert_array(walking.jumps).is_empty()
			var jumping: RefCounted = _watch(arena, subject, frames, 1.0)
			assert_array(jumping.jumps).has_size(1)
			var flagged: String = " ".join(jumping.jumps)
			assert_str(flagged).starts_with(String(subject.name) + " ")
	# Antes de desligar: desligado, o servidor não esquece os objetos.
	arena.free()
	InterpolationServer.set_server_enabled(false)


## Três passos de rede de `step` metros, cada um desenhado em `frames` quadros.
func _watch(arena: Arena, subject: Node3D, frames: int, step: float) -> RefCounted:
	var meter: RefCounted = JumpMeter.new()
	var target: Vector3 = subject.get("pos")
	InterpolationServer.push_state(subject)
	InterpolationServer.push_state(subject)
	for tick: int in 3:
		# Um salto só, no passo do meio; andar é em todos.
		if tick == 1 or step < 0.5:
			target.x += step
		subject.set("pos", target)
		InterpolationServer.push_state(subject)
		for frame: int in frames:
			InterpolationServer.interpolate_subject(subject, float(frame + 1) / frames)
			meter.sample(arena, DT / frames)
	return meter
