class_name Main
extends Node

## Junta o templo, a sala e a `Interface`. Com a sala aberta por argumento, o
## estado aparece também no título da janela, para os testes entre máquinas.
##
## Abre no menu. Em rede, depois de `--`: `--host [--players=N]` ou
## `--join=ENDEREÇO`, os dois com `--port=` opcional. Pela Epic: `--online
## [--players=N]` cria a sala, `--online=CÓDIGO` entra; `--relay` esconde o IP.
##
## Por código (menu e lobby): `play_alone`, `host_enet`, `join_enet`,
## `host_online`, `join_online` e `leave`. Cada abertura sai antes do que estiver
## aberto. Essas começam a partida sozinhas quando a sala enche; o menu usa
## `create_room`, `join_room` e `start_match`. Com `--enet[=ENDEREÇO]`, as duas
## primeiras usam ENet em vez da Epic, para testar o menu sem as chaves.

## A Epic não abriu a sala ou não deixou entrar. Vem antes de `ended`.
signal failed(failure: EosRoom.Failure)
## A sala acabou sozinha ou não abriu. O templo fica congelado até `leave`.
signal ended(reason: Session.Reason)
## Começo de `leave`, com o templo ainda de pé.
signal leaving
signal round_started(round_number: int)
## O anfitrião anuncia: o resultado e o ouro replicados podem chegar incompletos.
signal round_ended(result: MatchRules.Result, gold: int)

const RESULTS: Dictionary[MatchRules.Result, String] = {
	MatchRules.Result.VICTORY: "Vitória",
	MatchRules.Result.ESCAPE: "Fuga",
	MatchRules.Result.DEFEAT: "O templo virou",
}
const REASONS: Dictionary[Session.Reason, String] = {
	Session.Reason.LEFT: "você saiu",
	Session.Reason.HOST_LEFT: "o anfitrião saiu ou a conexão caiu",
	Session.Reason.CONNECT_FAILED: "não foi possível conectar",
	Session.Reason.REFUSED: "sala cheia",
}
## Quanto a janela espera a Epic apagar a sala antes de fechar assim mesmo.
const CLOSE_SECONDS: float = 3.0
## Código da sala do menu quando ela é por ENet.
const ENET_CODE: String = "LOCAL"
## Espera extra, no começo da rodada, por quem ainda acerta o relógio.
const SYNC_GRACE: float = 2.0
const FAILURES: Dictionary[EosRoom.Failure, String] = {
	EosRoom.Failure.NO_ADDON: "este jogo veio sem a biblioteca da Epic",
	EosRoom.Failure.NO_CREDENTIALS: "este jogo veio sem as chaves da Epic",
	EosRoom.Failure.NO_INTERNET: "sem internet",
	EosRoom.Failure.WRONG_CODE: "nenhuma sala com esse código",
	EosRoom.Failure.ROOM_FULL: "sala cheia",
	EosRoom.Failure.OLD_VERSION: "as versões do jogo são diferentes",
	EosRoom.Failure.SAME_PLAYER: "essa sala é deste mesmo computador",
	EosRoom.Failure.BUSY: "já existe uma sala aberta",
	EosRoom.Failure.CANCELED: "cancelado",
	EosRoom.Failure.SERVICE: "a Epic não respondeu como esperado",
}
## Robô do E2E. Fica fora dos builds: só é carregado com `--e2e`.
const E2E_DRIVER: String = "res://tests/e2e/driver.gd"

var view: PixelView = PixelView.new()
var lobby: GameLobby = GameLobby.new()
## Nula no E2E, que dirige a `Main` pela API e olha o fim da sala sem ninguém a fechar.
var ui: Interface
var arena: Arena
var music: Music = Music.new()
var pings: Pings = Pings.new(self)
## Os sons da rodada. Nulo fora dela.
var sound: TempleSound
## Nulo quando se joga sozinho.
var session: Session
## Só nas salas da Epic.
var room: EosRoom
## Motivo do fim da sala, ou -1 enquanto ela vive.
var closed: int = -1

var _players: int = 2
## Sala dos argumentos: começa sozinha quando enche.
var _auto_start: bool = true
## Endereço do `--enet`, ou vazio para o menu usar a Epic.
var _enet_address: String = ""
var _port: int = Session.PORT
## Quem já saiu da sala. Os ids da rede não se repetem.
var _gone: Array[int] = []
var _round: int = 0
var _ended_for: float = 0.0
## O resultado desta rodada já foi anunciado.
var _announced: bool = false
## Muda a cada `leave`, para as esperas da sala anterior desistirem.
var _attempt: int = 0
## Templo que só aquece os shaders, enquanto a sala não abre.
var _warming: Arena
var _warmed: bool = false
## Templo sem ninguém, atrás do menu e da sala de espera.
var _backdrop: Arena
var _title: String = ""
var _direct: bool = false


func _ready() -> void:
	ClockGuard.install()
	Controls.register()
	Options.current.load_file()
	add_child(UsbPad.new())
	add_child(ProgressKeeper.new())
	# Nomes fixos: o netfox acha cada nó pelo caminho, que precisa ser igual em todos.
	view.name = "View"
	view.world.name = "World"
	add_child(view)
	add_child(lobby)
	add_child(music)
	add_child(pings)
	var options: Dictionary[String, String] = {}
	for argument: String in OS.get_cmdline_user_args():
		var key: String = argument.get_slice("=", 0)
		options[key] = argument.substr(key.length() + 1)
	if options.has("--e2e") and ResourceLoader.exists(E2E_DRIVER):
		add_child((load(E2E_DRIVER) as GDScript).new())
	if options.has("--enet"):
		_enet_address = options["--enet"] if options["--enet"] != "" else "127.0.0.1"
		_port = options.get("--port", str(Session.PORT)).to_int()
	var direct: bool = options.has("--host") or options.has("--join") or options.has("--online")
	_direct = direct
	if not direct:
		open_menu()
	# Antes da sala, para ouvir também a falha que sai na hora.
	if not options.has("--e2e"):
		ui = Interface.new(self, not direct)
		add_child(ui)
		if not direct and Options.current.license != LicenseScreen.VERSION:
			ui.go(&"license")
	if direct:
		_open_room(options)


func play_alone() -> void:
	leave()
	# Em rede o netfox liga o relógio; sem peer, é à mão. Antes da rodada: quem
	# ouve `round_started` pode sair, e nada daqui pode religar o que parou.
	NetworkTime.start()
	start_round([multiplayer.get_unique_id()], 1)


## Só o templo, sem sala nem jogador.
func open_menu() -> void:
	leave()
	if _backdrop == null:
		_backdrop = Arena.new([])
		view.world.add_child(_backdrop)
	if not _warmed:
		_warm_up(_attempt)


## Sala do menu: espera `start_match`. Aberta, `lobby.me()` deixa de ser nulo.
func create_room(players: int = Session.MAX_PLAYERS) -> void:
	if _enet_address != "":
		host_enet(_port, players, false)
	else:
		host_online(players, false, false)


func join_room(code: String) -> void:
	if _enet_address == "":
		join_online(code)
	elif code.strip_edges().to_upper() != ENET_CODE:
		leave()
		var attempt: int = _attempt
		failed.emit(EosRoom.Failure.WRONG_CODE)
		if attempt == _attempt:
			_on_ended(Session.Reason.CONNECT_FAILED)
	else:
		join_enet(_enet_address, _port)


## Só no anfitrião. Vazio com a sala aberta: a Epic a desfez e ninguém mais entra.
func room_code() -> String:
	if session == null or not session.is_open() or not multiplayer.is_server():
		return ""
	if room != null:
		return room.code
	return ENET_CODE if _enet_address != "" else ""


func can_start() -> bool:
	return (
		session != null
		and session.is_open()
		and multiplayer.is_server()
		and arena == null
		and _ready_ids().size() >= 2
	)


## Quem ainda acerta o relógio espera a rodada seguinte.
func start_match() -> void:
	if can_start():
		_begin_for(_ready_ids(), 1)


func set_nickname(text: String) -> void:
	Options.current.nickname = text
	Options.current.save()
	if lobby.me() != null:
		lobby.introduce(Options.current.nickname)


func host_enet(port: int = Session.PORT, players: int = 2, auto_start: bool = true) -> void:
	if not await _new_session():
		return
	var error: Error = ERR_INVALID_PARAMETER
	if _is_port(port):
		_gather(players, auto_start)
		error = session.host(port)
	if error == OK:
		_open_lobby()
	else:
		_on_ended(Session.Reason.CONNECT_FAILED)


func join_enet(address: String, port: int = Session.PORT) -> void:
	if not await _new_session():
		return
	var error: Error = ERR_INVALID_PARAMETER
	if address != "" and _is_port(port):
		error = session.join(address, port)
	if error != OK:
		_on_ended(Session.Reason.CONNECT_FAILED)


func host_online(players: int = 2, relay_only: bool = false, auto_start: bool = true) -> void:
	if await _new_session():
		_gather(players, auto_start)
		_open_online("", true, relay_only)


func join_online(code: String, relay_only: bool = false) -> void:
	if await _new_session():
		_open_online(code, false, relay_only)


## Volta ao estado inicial: sem sala, sem templo e com o relógio parado. Vale a
## qualquer hora e não emite `ended`, porque quem chama já sabe.
func leave() -> void:
	leaving.emit()
	_attempt += 1
	if _warming != null:
		_warming.free()
		_warming = null
	# O anfitrião é sempre o 1: o que ele anunciou não vale para o próximo. E, para
	# quem sai com convidados na sala, o netfox não os vê partir.
	NetworkIdentityServer.erase_peer(1)
	for peer: int in multiplayer.get_peers():
		NetworkIdentityServer.erase_peer(peer)
	if session != null:
		# Antes de tudo: sair pela `EosRoom` também encerra a sessão.
		session.ended.disconnect(_on_ended)
	if NetworkTime.after_client_sync.is_connected(_on_room_changed):
		NetworkTime.after_client_sync.disconnect(_on_room_changed)
	if room != null:
		room.leave()
		# Com um pedido no ar, quem aposenta o nó é quem espera a resposta.
		if not room.is_busy():
			_retire(room)
		room = null
		get_tree().auto_accept_quit = true
	if session != null:
		session.leave()
		# Fora da árvore já, para o nome `Session` ficar livre; `free` falharia se
		# chamado de dentro de um sinal dela.
		remove_child(session)
		session.queue_free()
		session = null
	lobby.clear()
	if arena != null:
		arena.free()
		arena = null
		sound = null
	NetworkTime.stop()
	# Quem sai antes de acertar o relógio deixa o `NetworkTime.start` esperando, e
	# ele acordaria junto com o da próxima sala.
	for pending: Dictionary in NetworkTimeSynchronizer.on_initial_sync.get_connections():
		NetworkTimeSynchronizer.on_initial_sync.disconnect(pending["callable"])
	# O netfox só notaria o fim da sala no quadro seguinte, e pararia o relógio
	# que `play_alone` acabou de ligar.
	NetworkEvents._process(0.0)
	_players = 2
	_gone.clear()
	_round = 0
	_ended_for = 0.0
	_announced = false
	closed = -1
	_title = ""
	get_window().title = "Templo Torto"


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and room != null:
		_close_room(get_tree().quit)


## Sair direto deixaria na Epic uma sala sem ninguém, que o código ainda acha.
func _close_room(then: Callable) -> void:
	if room.code == "":
		then.call()
		return
	room.closed.connect(then, CONNECT_ONE_SHOT)
	get_tree().create_timer(CLOSE_SECONDS).timeout.connect(then)
	room.leave()


## A Epic pode ainda estar apagando a sala: liberado agora, o nó não ouviria a
## resposta.
func _retire(old: EosRoom) -> void:
	# Com o jogo fechando, o nó vai junto com a cena.
	if not is_inside_tree():
		return
	get_tree().create_timer(CLOSE_SECONDS).timeout.connect(old.queue_free)


func _exit_tree() -> void:
	NetworkTime.stop()


## O nome muda a cada rodada, para a rede não confundir o templo novo com o velho.
func start_round(ids: Array[int], round_number: int, looks: Array[int] = []) -> void:
	if _backdrop != null:
		_backdrop.free()
		_backdrop = null
	if arena != null:
		# Não usar queue_free(): o netfox registra por chamada adiada e acusaria nó fora da árvore.
		arena.free()
	_round = round_number
	_ended_for = 0.0
	_announced = false
	arena = Arena.new(ids, looks)
	arena.name = "Arena%d" % round_number
	view.world.add_child(arena)
	sound = TempleSound.new(arena)
	arena.add_child(sound)
	# A saída pode chegar antes do começo da rodada que ainda conta com ele.
	for id: int in _gone:
		arena.remove_player(id)
	round_started.emit(round_number)


## O primeiro desenho do templo prepara os shaders e pode travar quase 1 s em quem
## acabou de instalar. No meio da partida, isso vira salto na tela de todos.
func _warm_up(attempt: int) -> void:
	_warming = Arena.new([1, 2])
	view.world.add_child(_warming)
	_warming.add_child(Pings._ring(Pings.COLORS[0]))
	for frame: int in 3:
		await get_tree().process_frame
		if attempt != _attempt:
			return
	_warming.free()
	_warming = null
	_warmed = true


func _open_room(options: Dictionary[String, String]) -> void:
	var players: int = int(options.get("--players", "2"))
	var relay_only: bool = options.has("--relay")
	if options.has("--online"):
		if options["--online"] == "":
			host_online(players, relay_only)
		else:
			join_online(options["--online"], relay_only)
		return
	var typed: String = options.get("--port", str(Session.PORT))
	var port: int = typed.to_int() if typed.is_valid_int() else 0
	if options.has("--host"):
		host_enet(port, players)
	else:
		join_enet(options["--join"], port)


## Porta 0 abriria uma qualquer, que o convidado não teria como saber.
func _is_port(port: int) -> bool:
	return port > 0 and port <= 65535


## Sai do que estiver aberto e cria a `Session`. Falso se outro pedido, ou um
## `leave`, passou na frente durante a espera.
func _new_session() -> bool:
	leave()
	var attempt: int = _attempt
	if not _warmed:
		await _warm_up(attempt)
	if attempt != _attempt:
		return false
	# O laço do relógio da sala anterior só morre quando acorda. Se achasse a sala
	# nova aberta, mediria a hora do anfitrião antes de recebê-la.
	await get_tree().create_timer(NetworkTimeSynchronizer.sync_interval).timeout
	if attempt != _attempt:
		return false
	session = Session.new()
	add_child(session)
	session.ended.connect(_on_ended)
	session.peer_joined.connect(_on_player_joined)
	session.peer_left.connect(_on_player_left)
	return true


func _open_online(code: String, hosting: bool, relay_only: bool) -> void:
	var opening: EosRoom = EosRoom.new(session)
	var attempt: int = _attempt
	room = opening
	add_child(opening)
	get_tree().auto_accept_quit = false
	var failure: EosRoom.Failure
	if hosting:
		# Quem caiu ainda ocupa lugar na Epic por um tempo; com folga, ele volta logo.
		# O teto de verdade é o da `Session`.
		opening.max_players = _players + Session.SPARE_SLOTS
		failure = await opening.host(relay_only)
	else:
		failure = await opening.join(code, relay_only)
	if attempt != _attempt:
		_retire(opening)
		return
	# A janela pode ter fechado durante a espera.
	if not is_inside_tree():
		return
	if failure == EosRoom.Failure.NONE:
		if hosting:
			_open_lobby()
		return
	failed.emit(failure)
	if attempt == _attempt:
		# O nome em inglês é o que se procura no código quando alguém relata a falha.
		var detail: String = "%s (%s)" % [FAILURES[failure], EosRoom.Failure.find_key(failure)]
		_on_ended(Session.Reason.CONNECT_FAILED, detail)


## O host junta os jogadores até completar a sala.
func _gather(players: int, auto_start: bool) -> void:
	_auto_start = auto_start
	_players = clampi(players, 2, Session.MAX_PLAYERS)
	session.capacity = _players
	session.peer_joined.connect(_on_room_changed)
	session.peer_left.connect(_on_room_changed)
	NetworkTime.after_client_sync.connect(_on_room_changed)


func _open_lobby() -> void:
	lobby.open(_players)
	lobby.introduce(Options.current.nickname)


func _on_player_joined(id: int) -> void:
	if multiplayer.is_server():
		lobby.add(id)
	elif id == 1:
		lobby.introduce(Options.current.nickname)


## Em todos os lados: cada um tira o boneco de quem caiu.
func _on_player_left(id: int) -> void:
	if multiplayer.is_server():
		lobby.remove(id)
	_gone.append(id)
	if arena != null:
		arena.remove_player(id)


## Só no host. Sala cheia fica trancada; sem o menu, a primeira rodada começa quando
## ela enche e todos acertaram o relógio. Quem ocupa uma vaga depois espera a seguinte.
func _on_room_changed(id: int) -> void:
	if NetworkTime.is_client_synced(id):
		lobby.mark_ready(id)
	session.locked = multiplayer.get_peers().size() >= _players - 1
	if _auto_start and arena == null and session.locked and _ready_ids().size() >= _players:
		_begin_for(_ready_ids(), 1)


## O host e os convidados que já acertaram o relógio.
func _ready_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = [1]
	for guest: int in multiplayer.get_peers():
		if NetworkTime.is_client_synced(guest):
			ids.append(guest)
	return ids


## Só a quem joga: os outros montariam um templo sem o próprio boneco. O host fica
## por último, porque quem ouve `round_started` pode sair da sala.
func _begin_for(ids: PackedInt32Array, round_number: int) -> void:
	if session != null:
		lobby.begin(ids, Arena.relics_in(Balance.new()))
	var looks: PackedInt32Array = []
	for id: int in ids:
		var member: GameLobby.Member = lobby.find(id)
		looks.append(member.look if member != null else 0)
	for id: int in ids:
		if id != 1:
			_begin_round.rpc_id(id, ids, looks, round_number)
	_begin_round(ids, looks, round_number)


@rpc("authority", "call_local", "reliable")
func _begin_round(ids: PackedInt32Array, looks: PackedInt32Array, round_number: int) -> void:
	var typed: Array[int] = []
	typed.assign(ids)
	var typed_looks: Array[int] = []
	typed_looks.assign(looks)
	start_round(typed, round_number, typed_looks)


## Do host para quem joga, e o host por último, como em `_begin_for`.
func _announce_result() -> void:
	_announced = true
	var result: MatchRules.Result = arena.result
	var gold: int = arena.payout()
	for player: Player in arena.players:
		if player.id in multiplayer.get_peers():
			_on_result.rpc_id(player.id, result, gold)
	_on_result(result, gold)


@rpc("authority", "call_remote", "reliable")
func _on_result(result: MatchRules.Result, gold: int) -> void:
	# Um anfitrião modificado não escolhe quanto ouro fica guardado aqui.
	if RESULTS.has(result):
		var most: int = MatchRules.payout_of(result, Arena.gold_in(Balance.new()))
		round_ended.emit(result, clampi(gold, 0, most))


## A sala acabou: o relógio para e o templo, se houver, fica congelado.
func _on_ended(reason: Session.Reason, detail: String = "") -> void:
	closed = reason
	# O templo congelado não range nem escorrega.
	if sound != null:
		sound.queue_free()
		sound = null
	# Sem rede, `me()` passaria a apontar o anfitrião.
	lobby.clear()
	NetworkTime.stop()
	_show(detail if detail != "" else "Sala encerrada: %s" % REASONS[reason])
	ended.emit(reason)


func _process(delta: float) -> void:
	music.play(&"menu" if arena == null else &"temple")
	music.danger = sound != null and sound.danger != Danger.Level.SAFE
	view.shaking = sound != null and sound.danger == Danger.Level.TIPPING
	if closed >= 0 or (session == null and arena == null):
		return
	if arena == null:
		_show(_waiting())
		return
	for player: Player in arena.players:
		player.input.view_yaw = view.yaw()
	_show(status() + _vacancy())
	if session != null and multiplayer.is_server():
		lobby.report(arena.rules.delivered)
	if arena.result == MatchRules.Result.NONE or not multiplayer.is_server():
		return
	# Antes da espera, para um quadro longo não engolir o anúncio. Quem ouve
	# `round_ended` pode sair da sala.
	if not _announced:
		_announce_result()
		if arena == null or closed >= 0:
			return
	# Só o host conta a espera: os outros recebem a rodada nova.
	_ended_for += delta
	# Quem acabou de entrar ganha um tempo curto para acertar o relógio; sem ele,
	# perderia mais uma partida inteira.
	var late: bool = _ready_ids().size() <= multiplayer.get_peers().size()
	if _ended_for >= arena.balance.restart_after + (SYNC_GRACE if late else 0.0):
		_begin_for(_ready_ids(), _round + 1)


func _waiting() -> String:
	if not multiplayer.is_server():
		return "Esperando a próxima partida"
	if room == null:
		return "Esperando jogadores"
	if room.code != "":
		return "Sala %s | esperando jogadores" % room.code
	# Sem código e com a sessão aberta, a Epic desfez a sala e ninguém mais entra.
	return "A sala caiu, abra outra" if session.is_open() else "Falando com a Epic"


## Com vaga no meio da partida, o código continua à vista para quem quiser voltar.
func _vacancy() -> String:
	if room == null or room.code == "" or not multiplayer.is_server() or session.locked:
		return ""
	return " | sala %s" % room.code


func status() -> String:
	if arena.result != MatchRules.Result.NONE:
		return "%s: %d de ouro" % [RESULTS[arena.result], arena.payout()]
	var limit: float = arena.balance.limit_at(arena.elapsed)
	return "Ouro %d | inclinação %d de %d" % [arena.gold, arena.tilt.length(), limit]


func _show(text: String) -> void:
	if text != _title:
		_title = text
		if _direct:
			get_window().title = "Templo Torto | " + text
