extends Node

## Joga uma instância do `two_players.py`: `main.gd` o carrega com `--e2e`. Põe o
## robô no templo, mede saltos e imprime em linhas `E2E` o que o script compara.
## Todas as rodadas menos a última: vitória. Última: começa limpa e todos voltam a
## andar. São duas, ou `--e2e-rounds=N`.
## Com `--e2e-then-host=PORTA` ou `--e2e-then-join=PORTA`, ao fim sai da sala e
## joga outra no mesmo processo, no papel dado.
## Com `--enet` e `--e2e-menu=N`, abre a sala como o menu: o host cria para quatro e
## começa com N prontos; `--e2e-menu=0` entra pelo código.
## `--e2e-jump` (no host) teleporta uma relíquia 1 m, para provar que o teste pega.

const Bot: GDScript = preload("res://tests/e2e/bot.gd")
const JumpMeter: GDScript = preload("res://tests/e2e/jump_meter.gd")
const DEADLINE_SECONDS: float = 45.0
## Prazo a mais por rodada além de duas.
const EXTRA_ROUND_SECONDS: float = 25.0
## O resultado e o ouro chegam por diferença e sem garantia: espera um estado cheio.
const SETTLE_SECONDS: float = 1.0
## Quanto a última rodada anda antes de conferir.
const SECOND_ROUND_SECONDS: float = 2.0

var _main: Main
var _arena: Arena
var _meter: RefCounted
var _bot: Node
var _carrying: bool = false
var _round: int = 0
var _rounds: int = 2
var _present: int = 0
var _worst: float = 0.0
## O último da lista aponta o lado contrário ao da porta, uma vez por rodada.
var _pointed: bool = false
var _jumps: int = 0
var _failed: bool = false
var _age: float = 0.0
var _round_age: float = 0.0
var _ended_for: float = 0.0
var _spawns: Array[Vector3] = []
## Maior distância de cada um até onde nasceu: o robô vai e volta.
var _walked: Array[float] = []
var _done: bool = false
## Maior intervalo real entre quadros com o templo, para saber se um salto veio
## de travada da máquina.
var _frame_usec: int = 0
var _last_usec: int = 0
var _alone_for: float = 0.0
var _jump_ticks: int = 0
## Papel e porta da sala seguinte, ou vazio.
var _next_role: String = ""
var _next_port: int = 0
var _leaving: bool = false
## Prontos que o host espera na sala do menu, ou -1 sem ela.
var _menu_players: int = -1


func _ready() -> void:
	_main = get_parent() as Main
	# O robô nunca grava no progresso de quem joga, mesmo rodado com janela.
	ProgressFile.path = ""
	# O robô joga com o padrão: uma tecla trocada ou "alternar" o quebraria.
	Options.path = "user://e2e-sem-opcoes.cfg"
	Options.current.load_file()
	# Depois de tudo: a medida é feita no que já foi interpolado.
	process_priority = 1000
	Engine.max_fps = 60
	# Desligada sem janela; precisa ligar antes de o templo existir.
	InterpolationServer.set_server_enabled(true)
	if OS.get_cmdline_user_args().has("--e2e-jump"):
		NetworkTime.on_tick.connect(_inject_jump)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--e2e-rounds="):
			_rounds = argument.get_slice("=", 1).to_int()
		elif argument.begins_with("--e2e-menu="):
			_menu_players = argument.get_slice("=", 1).to_int()
		elif argument.begins_with("--e2e-then-"):
			_next_role = argument.get_slice("=", 0).trim_prefix("--e2e-then-")
			_next_port = argument.get_slice("=", 1).to_int()
	if _menu_players >= 0:
		_open_from_menu.call_deferred()
	_main.round_started.connect(func(number: int) -> void: print("E2E started ", number))
	_main.round_ended.connect(_on_round_ended)
	_main.pings.pinged.connect(_on_pinged)
	print("E2E up")


func _on_pinged(id: int) -> void:
	var order: int = _main.arena.players.find(_main.arena.player_with(id))
	print("E2E pinged %d at %s" % [order, _main.pings.spots[id].round()])


func _open_from_menu() -> void:
	_main.open_menu()
	if _menu_players > 0:
		_main.create_room(4)
	else:
		_main.join_room(" local ")


## O host não pode começar sozinho nem ser começado pela sala.
func _run_menu_room() -> void:
	var me: GameLobby.Member = _main.lobby.me()
	if me == null:
		return
	if me.nickname == "":
		_main.lobby.introduce("Anfitrião" if _menu_players > 0 else " Convidado\n")
	var ready: Array = _main.lobby.members.filter(
		func(member: GameLobby.Member) -> bool: return member.ready
	)
	if _main.can_start() and ready.size() == _menu_players and ready[-1].nickname != "":
		_main.start_match()


func _on_round_ended(result: MatchRules.Result, gold: int) -> void:
	print("E2E announced %s gold=%d" % [MatchRules.Result.keys()[result], gold])


## Sai e confere que nada sobrou antes de abrir a sala seguinte.
func _reopen() -> void:
	_main.leave()
	var left: bool = _main.arena == null and _main.session == null and _main.room == null
	var clear: bool = _main.closed == -1 and _main._round == 0 and _main._gone.is_empty()
	if not left or not clear or NetworkTime.is_initial_sync_done():
		_fail("sobrou estado da sala anterior")
	print("E2E left room")
	_arena = null
	_last_usec = 0
	_age = 0.0
	_leaving = false
	if _next_role == "host":
		_main.host_enet(_next_port, 2)
	else:
		_main.join_enet("127.0.0.1", _next_port)
	_next_role = ""


func _inject_jump(_delta: float, _tick: int) -> void:
	# Conta com o templo de pé: o relógio liga antes de a sala encher.
	if _arena == null:
		return
	_jump_ticks += 1
	if _jump_ticks == 30:
		_arena.items[0].pos.x += 1.0


func _process(delta: float) -> void:
	_age += delta
	if _main.closed >= 0:
		print("E2E ended ", Session.Reason.keys()[_main.closed])
		_finish()
	elif _age > DEADLINE_SECONDS + EXTRA_ROUND_SECONDS * (_rounds - 2):
		_fail("tempo estourado na rodada %d" % _round)
		_finish()
		get_tree().quit(1)
	elif _leaving:
		# Quem hospedou sai por último, depois que o convidado saiu por conta própria.
		if multiplayer.get_peers().is_empty():
			_reopen()
	elif _done:
		# O host sai por último: quem ficasse sem ele falharia.
		_alone_for += delta if multiplayer.get_peers().is_empty() else 0.0
		if not multiplayer.is_server() or _alone_for > 1.0:
			get_tree().quit(1 if _failed else 0)
	elif _main.arena == null and _menu_players >= 0:
		_run_menu_room()
	elif _main.arena != null:
		if _main.arena != _arena:
			_enter(_main.arena)
		_watch(delta)


func _enter(arena: Arena) -> void:
	if not NetworkTime.is_initial_sync_done():
		_fail("rodada antes do relógio")
	_arena = arena
	# Quem entrou depois começa na rodada em que os outros estão.
	_round = _main._round
	_round_age = 0.0
	_ended_for = 0.0
	_carrying = false
	_pointed = false
	_present = arena.players.size()
	_meter = JumpMeter.new()
	_walked.assign(arena.players.map(func(_player: Player) -> float: return 0.0))
	_spawns.assign(arena.players.map(func(player: Player) -> Vector3: return player.pos))
	for action: StringName in [&"left", &"right", &"up", &"down", &"act"]:
		Input.action_release(action)
	_bot = Bot.new()
	_bot.arena = arena
	_bot.me = multiplayer.get_unique_id()
	# Filho do templo: sai junto com ele.
	arena.add_child(_bot)
	for member: GameLobby.Member in _main.lobby.members:
		var player: Player = arena.player_with(member.id)
		if player == null:
			continue
		print("E2E member %s look=%d playing=%s" % [member.nickname, player.look, member.playing])
	print("E2E round %d %s players=%d" % [_round, arena.name, arena.players.size()])


func _watch(delta: float) -> void:
	_round_age += delta
	if _arena.players.size() != _present:
		_present = _arena.players.size()
		print("E2E left players=%d" % _present)
	# Um só busca a relíquia; os outros entram e esperam na ponte. Se ele cair, o
	# seguinte da lista assume.
	_bot.fetch = _arena.players.size() > 1 and _arena.players[1].id == _bot.me
	if not _pointed and _round_age > 1.0:
		_pointed = true
		if _arena.players[-1].id == _bot.me:
			_main.pings.point(Vector3(-4, 0, 3))
	if not _carrying and _arena.held_by(_bot.me) != null:
		_carrying = true
		print("E2E carrying")
	var now: int = Time.get_ticks_usec()
	# O `delta` da Godot corta as travadas longas, e o medidor acusaria como salto
	# o que se andou nelas.
	var elapsed: float = delta
	if _last_usec > 0:
		_frame_usec = maxi(_frame_usec, now - _last_usec)
		elapsed = (now - _last_usec) / 1e6
	_last_usec = now
	_meter.sample(_arena, elapsed)
	_worst = maxf(_worst, _meter.worst)
	for jump: String in _meter.jumps:
		_jumps += 1
		# Quem decide se salto reprova é o `two_players.py`.
		var where: Array = [_round, _round_age, NetworkTime.tick, jump]
		print("E2E JUMP rodada %d aos %.2f s (tick %d): %s" % where)
	_meter.jumps.clear()
	if _round < _rounds:
		if _arena.result != MatchRules.Result.NONE:
			_ended_for += delta
		if _ended_for >= SETTLE_SECONDS and _ended_for - delta < SETTLE_SECONDS:
			var result: String = MatchRules.Result.keys()[_arena.result]
			print("E2E result=%s gold=%d" % [result, _arena.payout()])
		return
	for order: int in _arena.players.size():
		var away: float = _arena.players[order].pos.distance_to(_spawns[order])
		_walked[order] = maxf(_walked[order], away)
	# Estado do templo velho apareceria como resultado, ouro ou relógio adiantado.
	var stale: bool = _arena.result != MatchRules.Result.NONE or _arena.gold != 0
	if stale or _arena.elapsed > _round_age + 1.0:
		_fail("estado velho: gold=%d elapsed=%.1f" % [_arena.gold, _arena.elapsed])
		_finish()
		get_tree().quit(1)
	elif _arena.elapsed >= SECOND_ROUND_SECONDS:
		for order: int in _arena.players.size():
			if _walked[order] < 1.0:
				_fail("jogador parado na última rodada: %s" % _arena.players[order].name)
		print("E2E last round ok")
		if _next_role == "host":
			_reopen()
		elif _next_role == "join":
			_leaving = true
		else:
			_finish()


func _fail(what: String) -> void:
	_failed = true
	print("E2E FAIL ", what)


func _finish() -> void:
	var rtt: int = floori(NetworkTimeSynchronizer.rtt * 1000.0)
	var frame: int = floori(_frame_usec / 1000.0)
	print("E2E done worst=%.3f jumps=%d rtt_ms=%d frame_ms=%d" % [_worst, _jumps, rtt, frame])
	_done = true
	# Sem sala não há quem esperar.
	if _main.closed >= 0:
		get_tree().quit(1 if _failed else 0)
