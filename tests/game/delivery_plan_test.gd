extends GdUnitTestSuite

## O templo é vencível: com 2, 3 e 4 jogadores existe um plano que entrega todas
## as relíquias sem virar. Os robôs só usam os comandos (`move` e `act`), então
## velocidade, alcance, escorregão e o limite que cai valem como no jogo.
## Plano: o primeiro jogador carrega, uma por vez; os outros ficam juntos no
## ponto que anula o puxão de todo o resto. Antes, o grupo pode esperar no
## centro: é o tempo de conversa, com o limite caindo. Com dois, o plano aguenta
## cerca de 3,5 minutos de conversa; com três ou quatro, 5.

const DT: float = 1.0 / 30.0
## Ordem das entregas, por índice em `Balance.layout`: coroa, vaso, máscara, vaso.
const ORDER: Array[int] = [5, 1, 0, 2]
const LEFT_VASE: int = 2
const DOOR: Vector2 = Vector2(8.5, 0)
const BRIDGE: Vector2 = Vector2(12.5, 0)
## Folga da borda para quem faz contrapeso.
const EDGE: float = 9.0


# O gdUnit4 lê `test_parameters` pela assinatura.
# gdlint: disable=unused-argument
func test_every_relic_leaves_with_two_three_and_four_players(
	players: int,
	wait: float,
	test_parameters: Array = [[2, 0.0], [3, 0.0], [4, 0.0], [2, 180.0], [3, 300.0], [4, 300.0]]
) -> void:
	# gdlint: enable=unused-argument
	var ids: Array[int] = []
	ids.assign(range(1, players + 1))
	var arena: Arena = auto_free(Arena.new(ids))
	add_child(arena)
	var fell: bool = false
	while arena.result == MatchRules.Result.NONE and arena.elapsed < wait + 120.0:
		if arena.elapsed < wait:
			for player: Player in arena.players:
				_go(player, Vector2.ZERO)
		else:
			_drive(arena)
		for player: Player in arena.players:
			player.simulate(DT)
			player.note_act()
			fell = fell or player.place() == Walker.Place.FALLEN
		arena.step(DT)
	assert_int(arena.result).is_equal(MatchRules.Result.VICTORY)
	assert_int(arena.rules.delivered).is_equal(ORDER.size())
	assert_int(arena.payout()).is_equal(600)
	assert_bool(fell).is_false()


## GDD, seção 4: ninguém resolve sozinho. Agachado, o colega não desliza.
func test_one_vase_alone_tips_the_temple_if_the_mate_stays_at_the_door() -> void:
	var arena: Arena = auto_free(Arena.new([1, 2]))
	add_child(arena)
	var mate: Player = arena.players[1]
	while arena.result == MatchRules.Result.NONE and arena.elapsed < 30.0:
		_carry(arena.players[0], arena.items[LEFT_VASE])
		mate.input.crouch = not _go(mate, DOOR)
		for player: Player in arena.players:
			player.simulate(DT)
			player.note_act()
		arena.step(DT)
	assert_int(arena.result).is_equal(MatchRules.Result.DEFEAT)
	assert_int(arena.rules.delivered).is_equal(1)


func _drive(arena: Arena) -> void:
	var carrier: Player = arena.players[0]
	var relic: Item = null
	for index: int in ORDER:
		if arena.items[index].state != Cargo.State.DELIVERED:
			relic = arena.items[index]
			break
	if relic == null:
		for player: Player in arena.players:
			player.input.act = false
			_leave(player)
		return
	_carry(carrier, relic)
	var helpers: Array[Player] = arena.players.slice(1)
	var pull: Vector2 = Vector2(carrier.pos.x, carrier.pos.z) * _weight_on_disc(carrier)
	for item: Item in arena.items:
		pull += Vector2(item.pos.x, item.pos.z) * item.cargo.weight(arena.balance)
	var spot: Vector2 = (-pull / helpers.size()).limit_length(EDGE)
	for helper: Player in helpers:
		_go(helper, spot)


## Busca a relíquia e a leva à ponte.
func _carry(carrier: Player, relic: Item) -> void:
	carrier.input.act = false
	if relic.holder == carrier.id or relic.state == Cargo.State.DELIVERED:
		_leave(carrier)
	elif carrier.place() == Walker.Place.BRIDGE:
		_go(carrier, DOOR)
	elif not _go(carrier, Vector2(relic.pos.x, relic.pos.z), 1.0):
		# Um toque é um passo apertado e outro solto.
		carrier.input.act = not carrier._acting


func _weight_on_disc(player: Player) -> float:
	return player.arena.balance.player_weight if player.place() == Walker.Place.DISC else 0.0


## Só sai do disco alinhado com a porta, senão cai.
func _leave(player: Player) -> void:
	var aligned: bool = player.pos.x > DOOR.x - 0.3 and absf(player.pos.z) < 0.5
	_go(player, BRIDGE if player.place() == Walker.Place.BRIDGE or aligned else DOOR)


## Anda até `to`; devolve falso quando já chegou.
func _go(player: Player, to: Vector2, near: float = 0.2) -> bool:
	var from: Vector2 = Vector2(player.pos.x, player.pos.z)
	var walking: bool = from.distance_to(to) > near
	player.input.move = from.direction_to(to) if walking else Vector2.ZERO
	return walking
