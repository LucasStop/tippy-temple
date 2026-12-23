extends GdUnitTestSuite

## US-07, convidado que cai: `Arena.remove_player`.

const DT: float = 1.0 / 30.0
const SMALL: int = 1
const STATUE: int = 3
## Passos do relógio depois da saída: mais que o histórico do netfox.
const AFTER_TICKS: int = 90

var _arena: Arena
var _errors: ErrorLog


## Erros e avisos da engine não reprovam um teste sozinhos.
class ErrorLog:
	extends Logger

	var seen: Array[String] = []

	func _log_error(
		_function: String,
		file: String,
		line: int,
		code: String,
		rationale: String,
		_editor_notify: bool,
		_error_type: int,
		_backtraces: Array[ScriptBacktrace]
	) -> void:
		seen.append("%s:%d %s %s" % [file, line, code, rationale])


func before_test() -> void:
	Controls.register()
	_errors = ErrorLog.new()
	OS.add_logger(_errors)
	_arena = _new_arena([1, 2])


func after_test() -> void:
	NetworkTime.stop()
	Input.action_release("jump")
	Input.action_release("right")
	_arena.free()
	InterpolationServer.set_server_enabled(false)
	OS.remove_logger(_errors)
	assert_array(_errors.seen).is_empty()


func _new_arena(ids: Array[int]) -> Arena:
	var arena: Arena = Arena.new(ids)
	add_child(arena)
	return arena


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / DT):
		for player: Player in _arena.players:
			player.simulate(DT)
			player.note_act()
		_arena.step(DT)


func _grab(item: int, player: int, at: Vector3) -> void:
	_arena.items[item].pos = at
	_arena.player_with(player).pos = at
	_arena.items[item].grab(_arena.player_with(player))


func _ids() -> Array:
	return _arena.players.map(func(player: Player) -> int: return player.id)


func test_the_player_and_his_weight_leave_the_temple() -> void:
	var gone: Player = _arena.players[1]
	gone.pos = Vector3(-8, 0, 0)
	_arena.remove_player(2)
	assert_bool(is_instance_valid(gone)).is_false()
	assert_array(_ids()).contains_exactly([1])
	_arena.items.map(func(item: Item) -> void: item.state = Cargo.State.LOST)
	_arena.players[0].pos = Vector3(0, 0, 8)
	_run(3.0)
	# Um jogador a 8 m numa partida de dois: 8 x 1,6 / 2.
	assert_vector(_arena.tilt).is_equal_approx(Vector2(0, 6.4), Vector2(0.01, 0.01))


func test_unknown_and_repeated_ids_do_nothing() -> void:
	_arena.remove_player(99)
	_arena.remove_player(0)
	assert_array(_ids()).contains_exactly([1, 2])
	_arena.remove_player(2)
	_arena.remove_player(2)
	assert_array(_ids()).contains_exactly([1])


func test_the_relic_stays_where_the_player_was() -> void:
	_grab(SMALL, 2, Vector3(2, 0, 3))
	_run(DT)
	# A rede moveu o jogador depois do último passo do templo, no meio de um pulo.
	_arena.players[1].pos = Vector3(2.5, 0.8, 3)
	_arena.remove_player(2)
	var relic: Item = _arena.items[SMALL]
	assert_int(relic.state).is_equal(Cargo.State.LOOSE)
	assert_int(relic.holder).is_equal(0)
	assert_vector(relic.pos).is_equal(Vector3(2.5, 0, 3))


func test_the_statue_stays_where_it_was_and_can_be_grabbed_again() -> void:
	_grab(STATUE, 2, Vector3(3, 0, 0))
	_run(DT)
	_arena.remove_player(2)
	var statue: Item = _arena.items[STATUE]
	assert_int(statue.state).is_equal(Cargo.State.LOOSE)
	assert_int(statue.holder).is_equal(0)
	assert_vector(statue.pos).is_equal(Vector3(3, 0, 0))


func test_a_grab_not_yet_attended_leaves_with_the_player() -> void:
	var relic: Item = _arena.items[SMALL]
	_arena.players[1].pos = relic.pos
	_arena.players[1].input.act = true
	_arena.players[1].note_act()
	_arena.remove_player(2)
	_run(DT)
	assert_int(relic.state).is_equal(Cargo.State.LOOSE)
	assert_int(relic.holder).is_equal(0)


func test_crossing_the_door_in_the_same_step_delivers_once() -> void:
	_grab(SMALL, 2, Vector3(9.9, 0, 0))
	_run(DT)
	# Chão acima do escorregão: solta antes de contar, a relíquia escorregaria.
	_arena.tilt = Vector2(-22, 0)
	_arena.players[1].pos = Vector3(10.1, 0, 0)
	_arena.remove_player(2)
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.DELIVERED)
	assert_int(_arena.items[SMALL].holder).is_equal(0)
	_run(1.0)
	assert_int(_arena.gold).is_equal(100)


func test_falling_in_the_same_step_still_loses_the_relic() -> void:
	_grab(SMALL, 2, Vector3(-9.9, 0, 0))
	_run(DT)
	_arena.players[1].pos = Vector3(-10.1, -0.2, 0)
	_arena.remove_player(2)
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.LOST)


func test_falling_in_the_same_step_leaves_the_statue_on_the_disc() -> void:
	_grab(STATUE, 2, Vector3(-9.8, 0, 0))
	_arena.items[STATUE].grip = Vector3(1.5, 0, 0)
	_run(DT)
	var at: Vector3 = _arena.items[STATUE].pos
	_arena.players[1].pos = Vector3(-11.5, -0.2, 0)
	_arena.remove_player(2)
	assert_int(_arena.items[STATUE].state).is_equal(Cargo.State.LOOSE)
	assert_vector(_arena.items[STATUE].pos).is_equal(at)


func test_a_guest_does_not_decide_about_the_load() -> void:
	_grab(SMALL, 2, Vector3(2, 0, 3))
	# Num convidado, o dono do templo é outro.
	_arena.set_multiplayer_authority(3, false)
	_arena.remove_player(2)
	assert_array(_ids()).contains_exactly([1])
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.HELD)


func test_the_match_stops_waiting_for_who_left() -> void:
	for player: Player in _arena.players:
		player.pos = Vector3.ZERO
	_run(DT)
	_arena.players[0].pos = Vector3(13, 0, 0)
	_arena.players[1].pos = Vector3(0, -0.1, 11)
	_run(4.0)
	assert_int(_arena.result).is_equal(MatchRules.Result.NONE)
	_arena.remove_player(2)
	_run(2.9)
	assert_int(_arena.result).is_equal(MatchRules.Result.NONE)
	_run(0.2)
	assert_int(_arena.result).is_equal(MatchRules.Result.ESCAPE)


func test_leaving_after_the_end_changes_neither_result_nor_gold() -> void:
	_grab(SMALL, 2, Vector3(9.9, 0, 0))
	_arena.rules.result = MatchRules.Result.DEFEAT
	_run(DT)
	_arena.players[1].pos = Vector3(10.1, 0, 0)
	_arena.remove_player(2)
	_run(DT)
	assert_int(_arena.result).is_equal(MatchRules.Result.DEFEAT)
	assert_int(_arena.gold).is_equal(0)
	_arena.remove_player(1)
	_run(4.0)
	assert_int(_arena.result).is_equal(MatchRules.Result.DEFEAT)


func _ticks(count: int) -> void:
	var until: int = NetworkTime.tick + count
	while NetworkTime.tick < until:
		await get_tree().process_frame


## Cada jogador que sai, sai de um ponto diferente do passo do netfox.
func test_leaving_with_the_network_clock_running_raises_no_error() -> void:
	InterpolationServer.set_server_enabled(true)
	_arena.free()
	_arena = _new_arena([1, 2, 3, 4, 5, 6])
	# Saída no mesmo quadro em que o templo nasce, antes do netfox se registrar.
	_arena.remove_player(6)
	# Posto no disco antes de o netfox gravar o estado; depois ele o desfaria.
	_grab(SMALL, 2, Vector3(2, 0, 3))
	NetworkTime.start()
	await _ticks(5)
	assert_int(_arena.items[SMALL].holder).is_equal(2)
	# Os sinais, com quantos argumentos cada um manda.
	var moments: Dictionary[Signal, int] = {
		NetworkTime.on_tick: 2,
		NetworkRollback.after_process_tick: 1,
		NetworkTime.after_tick_loop: 0,
		get_tree().process_frame: 0,
	}
	var id: int = 2
	for moment: Signal in moments:
		var leave: Callable = _arena.remove_player.bind(id)
		if moments[moment] > 0:
			leave = leave.unbind(moments[moment])
		moment.connect(leave, CONNECT_ONE_SHOT)
		await _ticks(5)
		assert_object(_arena.player_with(id)).is_null()
		id += 1
	await _ticks(AFTER_TICKS)
	assert_array(_ids()).contains_exactly([1])
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.LOOSE)
	assert_int(_arena.items[SMALL].holder).is_equal(0)
	assert_array(_errors.seen).is_empty()


## Templo com o relógio andando e interpolação, o jogador 1 com a relíquia. Ele
## é o local: os comandos vêm das ações, porque o netfox desfaz um `pos` posto à
## mão depois que o relógio começa.
func _start_carrying(at: Vector3) -> void:
	InterpolationServer.set_server_enabled(true)
	_arena.free()
	_arena = _new_arena([1, 2])
	_grab(SMALL, 1, at)
	NetworkTime.start()
	await _ticks(5)
	assert_int(_arena.items[SMALL].holder).is_equal(1)


func test_leaving_mid_jump_puts_the_relic_on_the_floor() -> void:
	await _start_carrying(Vector3(2, 0, 3))
	var carrier: Player = _arena.player_with(1)
	Input.action_press("jump")
	while carrier.pos.y < 0.3:
		await get_tree().process_frame
	_arena.remove_player(1)
	# Repetir antes do passo também não faz nada.
	_arena.remove_player(1)
	# Sai da lista na hora: a rodada seguinte monta os ids por ela.
	assert_array(_ids()).contains_exactly([2])
	await _ticks(10)
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.LOOSE)
	assert_int(_arena.items[SMALL].holder).is_equal(0)
	assert_float(_arena.items[SMALL].pos.y).is_equal(0.0)


## `after_tick_loop` vem antes de o netfox restaurar o estado do passo.
func test_leaving_from_inside_the_tick_loop_frees_the_relic() -> void:
	await _start_carrying(Vector3(2, 0, 3))
	NetworkTime.after_tick_loop.connect(_arena.remove_player.bind(1), CONNECT_ONE_SHOT)
	await _ticks(10)
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.LOOSE)
	assert_int(_arena.items[SMALL].holder).is_equal(0)


func test_leaving_right_after_crossing_the_door_delivers_once() -> void:
	await _start_carrying(Vector3(9.5, 0, 0))
	var carrier: Player = _arena.player_with(1)
	var leave_outside: Callable = func() -> void:
		if carrier in _arena.players and carrier.place() == Walker.Place.BRIDGE:
			assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.HELD)
			_arena.remove_player(1)
	NetworkTime.after_tick_loop.connect(leave_outside)
	# A ação anda para +x: é o rumo da porta.
	Input.action_press("right")
	while carrier in _arena.players:
		await get_tree().process_frame
	NetworkTime.after_tick_loop.disconnect(leave_outside)
	Input.action_release("right")
	await _ticks(10)
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.DELIVERED)
	assert_int(_arena.items[SMALL].holder).is_equal(0)
	assert_int(_arena.gold).is_equal(100)


func test_a_guest_also_drops_the_node_with_the_clock_running() -> void:
	await _start_carrying(Vector3(2, 0, 3))
	_arena.set_multiplayer_authority(3, false)
	var carrier: Player = _arena.player_with(1)
	_arena.remove_player(1)
	await _ticks(10)
	assert_bool(is_instance_valid(carrier)).is_false()
	# O destino da carga só muda quando o host mandar.
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.HELD)
