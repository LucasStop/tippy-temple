extends GdUnitTestSuite

## US-04 dentro da cena: as regras de fim estão em `tests/core/match_test.gd`.

const DT: float = 1.0 / 30.0
const LARGE: int = 0
const SMALL: int = 1
const OTHER_SMALL: int = 2
const STATUE: int = 3
const DOOR: Vector3 = Vector3(10.5, 0, 0)
const MAIN: PackedScene = preload("res://game/main.tscn")

var _arena: Arena

var _real_options: String = Options.path


## A cena principal carrega as opções; as de quem joga não podem mudar o teste.
func before() -> void:
	Options.path = create_temp_dir("round") + "/options.cfg"


func after() -> void:
	Options.path = _real_options


func before_test() -> void:
	_arena = auto_free(Arena.new([1, 2]))
	add_child(_arena)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / DT):
		for player: Player in _arena.players:
			player.simulate(DT)
			player.note_act()
		_arena.step(DT)


func _everyone_at(at: Vector3) -> void:
	for player: Player in _arena.players:
		player.pos = at


func test_leaving_together_with_a_relic_wins_all_the_gold() -> void:
	_everyone_at(Vector3.ZERO)
	_run(DT)
	_arena.items[SMALL].pos = DOOR
	_arena.items[LARGE].pos = DOOR
	_everyone_at(Vector3(13, 0, 0))
	_run(2.9)
	assert_int(_arena.result).is_equal(MatchRules.Result.NONE)
	_run(0.2)
	assert_int(_arena.result).is_equal(MatchRules.Result.VICTORY)
	assert_int(_arena.payout()).is_equal(350)


func test_leaving_empty_handed_is_an_escape_even_if_a_statue_went_out() -> void:
	_everyone_at(Vector3.ZERO)
	_run(DT)
	_arena.items[STATUE].pos = DOOR
	_everyone_at(Vector3(13, 0, 0))
	_run(3.1)
	assert_int(_arena.result).is_equal(MatchRules.Result.ESCAPE)
	assert_int(_arena.payout()).is_equal(0)


func test_too_much_weight_on_one_side_flips_the_temple() -> void:
	_arena.items[SMALL].pos = DOOR
	for order: int in 2:
		var player: Player = _arena.players[order]
		var relic: Item = _arena.items[[LARGE, OTHER_SMALL][order]]
		player.pos = Vector3(-9, 0, 0)
		player.input.crouch = true
		relic.pos = player.pos
		relic.grab(player)
	_run(2.0)
	assert_int(_arena.result).is_equal(MatchRules.Result.NONE)
	_run(4.0)
	assert_int(_arena.result).is_equal(MatchRules.Result.DEFEAT)
	assert_int(_arena.payout()).is_equal(50)
	_everyone_at(Vector3(13, 0, 0))
	_run(4.0)
	assert_float(_arena.tilt.length()).is_equal_approx(_arena.balance.max_tilt, 0.01)
	# Sair com relíquia depois da derrota não paga nada.
	assert_int(_arena.payout()).is_equal(50)


func test_the_group_waits_for_who_fell() -> void:
	_everyone_at(Vector3.ZERO)
	_run(DT)
	_arena.items[SMALL].pos = DOOR
	_arena.players[0].pos = Vector3(13, 0, 0)
	_arena.players[1].pos = Vector3(0, -0.1, 11)
	_run(7.5)
	assert_int(_arena.result).is_equal(MatchRules.Result.NONE)
	_run(4.0)
	assert_int(_arena.result).is_equal(MatchRules.Result.VICTORY)


func test_a_delivered_relic_counts_once() -> void:
	_arena.items[SMALL].pos = DOOR
	_run(1.0)
	assert_int(_arena.gold).is_equal(100)


func test_the_clients_receive_the_result_and_the_gold() -> void:
	var synced: Array[String] = []
	for child: Node in _arena.get_children():
		if child is StateSynchronizer:
			synced = child.properties
	assert_array(synced).contains([":result", ":gold"])
	# O cliente não roda as regras: calcula o pagamento só com o que recebeu.
	_arena.gold = 200
	_arena.result = MatchRules.Result.VICTORY
	assert_int(_arena.payout()).is_equal(200)
	_arena.result = MatchRules.Result.DEFEAT
	assert_int(_arena.payout()).is_equal(100)


func test_the_arena_follows_the_clock_of_the_rules() -> void:
	_run(2.0)
	assert_float(_arena.elapsed).is_equal_approx(2.0, DT)


func test_a_new_round_starts_five_seconds_after_the_end() -> void:
	var main: Main = auto_free(MAIN.instantiate())
	add_child(main)
	main.play_alone()
	assert_int(main.arena.players[0].id).is_equal(main.multiplayer.get_unique_id())
	# O 2 nunca se conectou: a rodada nova é só de quem está na sala. Que ela mantém
	# os conectados e inclui quem chegou no meio, o `two_players.py` confere.
	main.start_round([1, 2], 1)
	var first: Arena = main.arena
	var first_name: StringName = first.name
	first.result = MatchRules.Result.DEFEAT
	main._process(4.9)
	assert_object(main.arena).is_same(first)
	assert_str(main._title).is_equal("O templo virou: 0 de ouro")
	main._process(0.2)
	assert_object(main.arena).is_not_same(first)
	assert_bool(is_instance_valid(first)).is_false()
	assert_str(main.arena.name).is_not_equal(first_name)
	var ids: Array = main.arena.players.map(func(player: Player) -> int: return player.id)
	assert_array(ids).contains_exactly([1])
	assert_int(main.arena.result).is_equal(MatchRules.Result.NONE)
	var second: Arena = main.arena
	second.result = MatchRules.Result.DEFEAT
	main._process(4.9)
	assert_object(main.arena).is_same(second)


## Quem espera na sala não tem o templo: mandar o estado dele seria lixo na rede.
func test_the_temple_is_only_sent_to_who_plays_in_it() -> void:
	var arena: Arena = auto_free(Arena.new([1, 7]))
	add_child(arena)
	var filters: Array[PeerVisibilityFilter] = []
	for sync: Node in arena.find_children("*", "", true, false):
		if sync is StateSynchronizer:
			filters.append((sync as StateSynchronizer).visibility_filter)
		elif sync is RollbackSynchronizer:
			filters.append((sync as RollbackSynchronizer).visibility_filter)
	assert_int(filters.size()).is_equal(3)
	for filter: PeerVisibilityFilter in filters:
		assert_bool(filter.get_visibility_for(7)).is_true()
		assert_bool(filter.get_visibility_for(8)).is_false()


## A tela do fim conta as relíquias pelo estado: a que sai depois não vale.
func test_a_relic_that_leaves_after_the_end_is_not_delivered() -> void:
	_arena.rules.result = MatchRules.Result.DEFEAT
	_arena.items[SMALL].pos = DOOR
	_arena.step(DT)
	assert_int(_arena.items[SMALL].state).is_equal(Cargo.State.LOST)
	assert_int(_arena.rules.delivered).is_equal(0)


func test_a_result_from_the_network_is_checked() -> void:
	var main: Main = auto_free(MAIN.instantiate())
	add_child(main)
	var seen: Array = []
	main.round_ended.connect(func(result: int, gold: int) -> void: seen.append([result, gold]))
	main._on_result(99, 0)
	main._on_result(MatchRules.Result.VICTORY, 1000000000)
	main._on_result(MatchRules.Result.VICTORY, -5)
	main._on_result(MatchRules.Result.VICTORY, 350)
	main._on_result(MatchRules.Result.DEFEAT, 600)
	main._on_result(MatchRules.Result.ESCAPE, 600)
	var won: int = MatchRules.Result.VICTORY
	var lost: int = MatchRules.Result.DEFEAT
	var fled: int = MatchRules.Result.ESCAPE
	assert_array(seen).contains_exactly([[won, 600], [won, 0], [won, 350], [lost, 300], [fled, 0]])


## O anfitrião que cai também paga: o ouro do estado replicado tem o mesmo teto.
func test_the_replicated_gold_is_checked() -> void:
	_arena.gold = 1000000000
	assert_int(_arena.gold).is_equal(600)
	_arena.gold = -5
	assert_int(_arena.gold).is_equal(0)
