class_name Main
extends Node

## Protótipo cinza. Sem HUD, porque telas dependem de protótipo aprovado: o
## estado da partida aparece no título da janela.
##
## Sozinho por padrão. Em rede, depois de `--`: `--host [--players=N]` ou
## `--join=ENDEREÇO`, os dois com `--port=` opcional. Pela Epic: `--online
## [--players=N]` cria a sala, `--online=CÓDIGO` entra; `--relay` esconde o IP.

const RESULTS: Dictionary[MatchRules.Result, String] = {
	MatchRules.Result.VICTORY: "Vitória",
	MatchRules.Result.ESCAPE: "Fuga",
	MatchRules.Result.DEFEAT: "O templo virou",
}
const REASONS: Dictionary[Session.Reason, String] = {
	Session.Reason.LEFT: "você saiu",
	Session.Reason.HOST_LEFT: "o anfitrião saiu",
	Session.Reason.CONNECT_FAILED: "não foi possível conectar",
	Session.Reason.REFUSED: "sala cheia",
}
## Quanto a janela espera a Epic apagar a sala antes de fechar assim mesmo.
const CLOSE_SECONDS: float = 3.0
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
var arena: Arena
## Nulo quando se joga sozinho.
var session: Session
## Só nas salas da Epic.
var room: EosRoom
## Motivo do fim da sala, ou -1 enquanto ela vive.
var closed: int = -1

var _players: int = 2
## Quem já saiu da sala. Os ids da rede não se repetem.
var _gone: Array[int] = []
var _round: int = 0
var _ended_for: float = 0.0
var _title: String = ""


func _ready() -> void:
	Controls.register()
	Options.current.load_file()
	add_child(UsbPad.new())
	# Nomes fixos: o netfox acha cada nó pelo caminho, que precisa ser igual em todos.
	view.name = "View"
	view.world.name = "World"
	add_child(view)
	var options: Dictionary[String, String] = {}
	for argument: String in OS.get_cmdline_user_args():
		var key: String = argument.get_slice("=", 0)
		options[key] = argument.substr(key.length() + 1)
	if options.has("--e2e") and ResourceLoader.exists(E2E_DRIVER):
		add_child((load(E2E_DRIVER) as GDScript).new())
	if options.has("--host") or options.has("--join") or options.has("--online"):
		_open_room(options)
	else:
		start_round([multiplayer.get_unique_id()], 1)
		# Em rede o netfox liga o relógio; sem peer, é à mão.
		NetworkTime.start()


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


func _exit_tree() -> void:
	NetworkTime.stop()


## O nome muda a cada rodada, para a rede não confundir o templo novo com o velho.
func start_round(ids: Array[int], round_number: int) -> void:
	if arena != null:
		# Não usar queue_free(): o netfox registra por chamada adiada e acusaria nó fora da árvore.
		arena.free()
	_round = round_number
	_ended_for = 0.0
	arena = Arena.new(ids)
	arena.name = "Arena%d" % round_number
	view.world.add_child(arena)
	# A saída pode chegar antes do começo da rodada que ainda conta com ele.
	for id: int in _gone:
		arena.remove_player(id)


## O primeiro desenho do templo prepara os shaders e pode travar quase 1 s em quem
## acabou de instalar. No meio da partida, isso vira salto na tela de todos.
func _warm_up() -> void:
	var temple: Arena = Arena.new([1, 2])
	view.world.add_child(temple)
	for frame: int in 3:
		await get_tree().process_frame
	temple.free()


func _open_room(options: Dictionary[String, String]) -> void:
	await _warm_up()
	session = Session.new()
	add_child(session)
	session.ended.connect(_on_ended)
	session.peer_left.connect(_on_player_left)
	_players = clampi(int(options.get("--players", "2")), 2, Session.MAX_PLAYERS)
	if options.has("--online"):
		_open_online(options["--online"], options.has("--relay"))
		return
	var port: String = options.get("--port", str(Session.PORT))
	# Porta 0 abriria uma qualquer, que o convidado não teria como saber.
	var valid: bool = port.is_valid_int() and port.to_int() > 0 and port.to_int() <= 65535
	if not valid or options.get("--join", "x") == "":
		_on_ended(Session.Reason.CONNECT_FAILED)
		return
	var error: Error
	if options.has("--host"):
		_gather()
		error = session.host(port.to_int())
	else:
		error = session.join(options["--join"], port.to_int())
	if error != OK:
		_on_ended(Session.Reason.CONNECT_FAILED)


func _open_online(code: String, relay_only: bool) -> void:
	room = EosRoom.new(session)
	add_child(room)
	get_tree().auto_accept_quit = false
	var failure: EosRoom.Failure
	if code == "":
		_gather()
		# Quem caiu ainda ocupa lugar na Epic por um tempo; com folga, ele volta logo.
		# O teto de verdade é o da `Session`.
		room.max_players = _players + Session.SPARE_SLOTS
		failure = await room.host(relay_only)
	else:
		failure = await room.join(code, relay_only)
	# A janela pode ter fechado durante a espera.
	if failure != EosRoom.Failure.NONE and is_inside_tree():
		_on_ended(Session.Reason.CONNECT_FAILED)
		# O nome em inglês é o que se procura no código quando alguém relata a falha.
		_show("%s (%s)" % [FAILURES[failure], EosRoom.Failure.find_key(failure)])


## O host junta os jogadores até completar a sala.
func _gather() -> void:
	session.capacity = _players
	session.peer_joined.connect(_on_room_changed)
	session.peer_left.connect(_on_room_changed)
	NetworkTime.after_client_sync.connect(_on_room_changed)


## Em todos os lados: cada um tira o boneco de quem caiu.
func _on_player_left(id: int) -> void:
	_gone.append(id)
	if arena != null:
		arena.remove_player(id)


## Só no host. Sala cheia fica trancada; a primeira rodada começa quando ela enche
## e todos acertaram o relógio. Quem ocupa uma vaga depois espera a seguinte.
func _on_room_changed(_id: int) -> void:
	session.locked = multiplayer.get_peers().size() >= _players - 1
	if arena == null and session.locked and _ready_ids().size() >= _players:
		_begin_for(_ready_ids(), 1)


## O host e os convidados que já acertaram o relógio.
func _ready_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = [1]
	for guest: int in multiplayer.get_peers():
		if NetworkTime.is_client_synced(guest):
			ids.append(guest)
	return ids


## Só a quem joga: os outros montariam um templo sem o próprio boneco.
func _begin_for(ids: PackedInt32Array, round_number: int) -> void:
	for id: int in ids:
		_begin_round.rpc_id(id, ids, round_number)


@rpc("authority", "call_local", "reliable")
func _begin_round(ids: PackedInt32Array, round_number: int) -> void:
	var typed: Array[int] = []
	typed.assign(ids)
	start_round(typed, round_number)


## A sala acabou: o relógio para e o templo, se houver, fica congelado.
func _on_ended(reason: Session.Reason) -> void:
	closed = reason
	NetworkTime.stop()
	_show("Sala encerrada: %s" % REASONS[reason])


func _process(delta: float) -> void:
	if closed >= 0:
		return
	if arena == null:
		_show(_waiting())
		return
	for player: Player in arena.players:
		player.input.view_yaw = view.yaw()
	_show(status() + _vacancy())
	# Só o host conta a espera: os outros recebem a rodada nova.
	if arena.result != MatchRules.Result.NONE and multiplayer.is_server():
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
		get_window().title = "Templo Torto | " + text
