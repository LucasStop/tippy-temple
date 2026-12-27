class_name EosRoom
extends Node

## Sala pela Epic (lobby e P2P do EOSG): abre o transporte e o entrega à
## `Session`. Nenhum tipo do addon aparece aqui, para o jogo abrir sem ele: os
## scripts são carregados por caminho e chamados pelo nome.
##
## `host` e `join` respondem por que não deu. Depois de `NONE`, a entrada segue
## pelos sinais da `Session`, como no ENet: partida trancada é `REFUSED`.
##
## O nó precisa viver até `host` e `join` responderem: liberado no meio, a sala
## que a Epic ainda criar fica sem ninguém para apagar.

## A Epic respondeu ao pedido de sair ou de apagar a sala.
signal closed

enum Failure {
	NONE,
	NO_ADDON,
	NO_CREDENTIALS,
	NO_INTERNET,
	WRONG_CODE,
	ROOM_FULL,
	OLD_VERSION,
	SAME_PLAYER,
	BUSY,
	CANCELED,
	SERVICE,
}

const ADDON: String = "res://addons/epic-online-services-godot/"
## Gerado no build e fora do git: `const VALUES` com as chaves `EOS_*`.
const CREDENTIALS_FILE: String = "res://net/eos_credentials.gd"
const REQUIRED: PackedStringArray = [
	"EOS_PRODUCT_ID",
	"EOS_SANDBOX_ID",
	"EOS_DEPLOYMENT_ID",
	"EOS_CLIENT_ID",
	"EOS_CLIENT_SECRET",
]
## Sem 0, O, 1, I e L, que se confundem ao ditar.
const ALPHABET: String = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
const CODE_LENGTH: int = 5
## Nome do soquete P2P e balde das salas.
const ROOM: String = "templo"
## Prazo do SDK para uma chamada esperar a rede (o padrão é 30 s). Só vale quando
## ele se sabe offline, e o desktop começa online: o tempo real não foi medido.
const NETWORK_SECONDS: float = 8.0
## A busca da Epic demora um pouco a achar sala recém-criada: medido no Palco Abaixo em
## 2026-12-26, quem digitou o código em menos de 1 s recebeu "nenhuma sala".
const SEARCHES: int = 4
## Valores de `EOS.Result`, `EOS.P2P.RelayControl` e `HLobby.LeaveReason`,
## conferidos com o addon em `tests/net/eos_test.gd`.
const OFFLINE_RESULTS: Array[int] = [1, 27, 41]
const NOT_FOUND: int = 18
const TOO_MANY_PLAYERS: int = 9004
const ALLOW_RELAYS: int = 1
const FORCE_RELAYS: int = 2
## `KICKED` e `DESTROYED`: o host não nos quer mais na sala, ou ela acabou.
const ENDED_BY_HOST: Array[int] = [1, 2]

## Código da sala aberta, para mostrar na tela. Nunca vai para o log.
var code: String = ""
var sdk: String = "IEOS"
## Vagas da sala a criar. Menos que o total só para provar `ROOM_FULL` à mão.
var max_players: int = Session.MAX_PLAYERS
## Segundos entre uma busca vazia e a próxima.
var search_wait: float = 1.0

var _session: Session
var _credentials: Callable
## `HLobbies` e a sala em que se está (`HLobby`).
var _lobbies: Object
var _lobby: Object
var _hosting: bool = false
var _busy: bool = false
## Muda a cada `leave`, para a tentativa em andamento desistir.
var _attempt: int = 0


func _init(session: Session, credentials: Callable = load_credentials) -> void:
	_session = session
	_credentials = credentials
	_session.ended.connect(_close_lobby.unbind(1))


func _exit_tree() -> void:
	# Só se a sala é nossa: a sessão pode ser de outro transporte.
	if (_busy or _lobby != null) and is_instance_valid(_session):
		leave()


## Variáveis de ambiente por cima do arquivo do build; vazio se faltar alguma.
static func load_credentials(
	env: Callable = Callable(OS, "get_environment"), path: String = CREDENTIALS_FILE
) -> Dictionary:
	var values: Dictionary = {}
	if ResourceLoader.exists(path):
		values = (load(path).VALUES as Dictionary).duplicate()
	for key: String in REQUIRED + PackedStringArray(["EOS_ENCRYPTION_KEY"]):
		# Chave colada costuma trazer espaço ou quebra de linha.
		var value: String = str(env.call(key)).strip_edges()
		if value == "":
			value = str(values.get(key, "")).strip_edges()
		if value != "":
			values[key] = value
		else:
			values.erase(key)
	for key: String in REQUIRED:
		if not values.has(key):
			return {}
	return values


static func new_code() -> String:
	var result: String = ""
	for i: int in CODE_LENGTH:
		result += ALPHABET[randi() % ALPHABET.length()]
	return result


## O código como a sala o guarda, ou vazio se o digitado não puder ser um.
static func normalize_code(text: String) -> String:
	var result: String = text.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if result.length() != CODE_LENGTH:
		return ""
	for letter: String in result:
		if not ALPHABET.contains(letter):
			return ""
	return result


static func failure_from(result: int) -> Failure:
	if result in OFFLINE_RESULTS:
		return Failure.NO_INTERNET
	if result == TOO_MANY_PLAYERS:
		return Failure.ROOM_FULL
	return Failure.SERVICE


## `relay_only` passa tudo pela retransmissão da Epic e esconde o IP.
func host(relay_only: bool = false) -> Failure:
	if _busy or _session.is_open():
		return Failure.BUSY
	_busy = true
	var failure: Failure = await _host(relay_only, _attempt)
	_busy = false
	return failure


func join(typed: String, relay_only: bool = false) -> Failure:
	if _busy or _session.is_open():
		return Failure.BUSY
	_busy = true
	var failure: Failure = await _join(normalize_code(typed), relay_only, _attempt)
	_busy = false
	return failure


## `host` ou `join` ainda não respondeu: o nó não pode ser liberado.
func is_busy() -> bool:
	return _busy


## Sai da sala, ou desiste de entrar. O host apaga a sala.
func leave() -> void:
	_attempt += 1
	_session.leave()
	_close_lobby()


func _host(relay_only: bool, attempt: int) -> Failure:
	var failure: Failure = await _sign_in(relay_only, attempt)
	if attempt != _attempt:
		return Failure.CANCELED
	if failure != Failure.NONE:
		return failure
	# ponytail: 31^5 códigos sem conferir repetição; conferir se houver salas demais.
	var wanted: String = new_code()
	var lobby: Object = await (
		_lobbies
		. create_lobby_async(
			{
				max_players = max_players,
				bucket_id = ROOM,
				presence_enabled = false,
				allow_invites = false,
				allow_host_migration = false,
				attributes = {code = wanted, version = _version()},
			}
		)
	)
	if lobby != null:
		_use(lobby, true)
	# Quem desistiu não quer saber do erro.
	if attempt != _attempt:
		_close_lobby()
		return Failure.CANCELED
	if lobby == null:
		return _failed("criar a sala", _lobbies.last_result)
	if _session.host_peer(_server_peer()) != OK:
		_close_lobby()
		return Failure.SERVICE
	code = wanted
	return Failure.NONE


func _join(wanted: String, relay_only: bool, attempt: int) -> Failure:
	if wanted == "":
		return Failure.WRONG_CODE
	var failure: Failure = await _sign_in(relay_only, attempt)
	if attempt != _attempt:
		return Failure.CANCELED
	if failure != Failure.NONE:
		return failure
	var found: Array = await _search(wanted, attempt)
	if attempt != _attempt:
		return Failure.CANCELED
	var refusal: Failure = _why_not(found)
	if refusal != Failure.NONE:
		return refusal
	return await _enter(found[0], wanted, attempt)


## Procura de novo enquanto a resposta vier vazia e sem erro.
func _search(wanted: String, attempt: int) -> Array:
	var filters: Array = [{key = "bucket", value = ROOM}, {key = "code", value = wanted}]
	var found: Array = await _lobbies.search_by_attribute_async(filters)
	for again: int in SEARCHES - 1:
		if attempt != _attempt or not found.is_empty() or _lobbies.last_result != 0:
			break
		await get_tree().create_timer(search_wait).timeout
		if attempt == _attempt:
			found = await _lobbies.search_by_attribute_async(filters)
	return found


## Por que não entrar no que a busca devolveu.
func _why_not(found: Array) -> Failure:
	if found.is_empty():
		# Busca sem erro e sem resultado é código errado.
		var result: int = _lobbies.last_result
		return Failure.WRONG_CODE if result == 0 else _failed("procurar a sala", result)
	var target: Object = found[0]
	# Sala sem dono é sala acabando: o host caiu dela.
	if target.owner_product_user_id == "":
		return Failure.WRONG_CODE
	if target.get_attribute_value("version", "") != _version():
		return Failure.OLD_VERSION
	# O login é por aparelho: outra cópia no mesmo usuário do sistema é o mesmo jogador.
	if target.is_owner():
		return Failure.SAME_PLAYER
	return Failure.NONE if target.open_slots > 0 else Failure.ROOM_FULL


func _enter(target: Object, wanted: String, attempt: int) -> Failure:
	var lobby: Object = await _lobbies.join_async(target)
	if lobby != null:
		_use(lobby, false)
	if attempt != _attempt:
		_close_lobby()
		return Failure.CANCELED
	if lobby == null:
		var failure: Failure = _failed("entrar na sala", _lobbies.last_result)
		# A sala sumiu entre a busca e a entrada. Nas outras etapas, `NotFound`
		# não tem a ver com o código digitado.
		return Failure.WRONG_CODE if _lobbies.last_result == NOT_FOUND else failure
	# O host pode ter saído enquanto entrávamos.
	if lobby.owner_product_user_id == "":
		_close_lobby()
		return Failure.WRONG_CODE
	if _session.join_peer(_client_peer(lobby.owner_product_user_id)) != OK:
		_close_lobby()
		return Failure.SERVICE
	code = wanted
	return Failure.NONE


## Plataforma, login anônimo por aparelho e retransmissão. A plataforma e o login
## valem até o jogo fechar, então só o que falta é feito de novo.
func _sign_in(relay_only: bool, attempt: int) -> Failure:
	if not Engine.has_singleton(sdk):
		return Failure.NO_ADDON
	var values: Dictionary = _credentials.call()
	if values.is_empty():
		return Failure.NO_CREDENTIALS
	# Os scripts do EOSG se procuram por estes nomes, os dos autoloads do plugin.
	_service("EOSGRuntime", "runtime.gd")
	var platform: Node = _service("HPlatform", "heos/hplatform.gd")
	var auth: Node = _service("HAuth", "heos/hauth.gd")
	_lobbies = _service("HLobbies", "heos/hlobbies.gd")
	var p2p: Node = _service("HP2P", "heos/hp2p.gd")
	await get_tree().process_frame
	if not platform.is_ready():
		platform.task_network_timeout_seconds = NETWORK_SECONDS
		if not await platform.setup_eos_async(_platform_credentials(values)):
			return _failed("iniciar a plataforma", platform.last_result)
	if not auth.is_logged_in():
		if not await auth.login_anonymous_async("Jogador"):
			return _failed("entrar na Epic", auth.last_result)
	# A escolha fica na plataforma, então é refeita a cada sala. Quem desistiu não
	# pode trocar a da sala que veio depois: ela pode estar escondendo o IP.
	var control: int = FORCE_RELAYS if relay_only else ALLOW_RELAYS
	if attempt == _attempt and not p2p.set_relay_control(control):
		return _failed("escolher a retransmissão", p2p.last_result)
	return Failure.NONE


func _service(service: String, script: String) -> Node:
	var root: Window = get_tree().root
	var node: Node = root.get_node_or_null(service)
	if node == null:
		node = load(ADDON + script).new()
		node.name = service
		root.add_child.call_deferred(node)
	return node


func _platform_credentials(values: Dictionary) -> Object:
	var credentials: Object = load(ADDON + "heos/hcredentials.gd").new()
	credentials.product_name = str(ProjectSettings.get_setting("application/config/name"))
	credentials.product_version = _version()
	for key: String in values:
		credentials.set(key.trim_prefix("EOS_").to_lower(), str(values[key]))
	return credentials


func _server_peer() -> MultiplayerPeer:
	var peer: MultiplayerPeer = ClassDB.instantiate("EOSGMultiplayerPeer")
	return peer if peer.create_server(ROOM) == OK else null


func _client_peer(owner_id: String) -> MultiplayerPeer:
	var peer: MultiplayerPeer = ClassDB.instantiate("EOSGMultiplayerPeer")
	return peer if peer.create_client(ROOM, owner_id) == OK else null


func _use(lobby: Object, hosting: bool) -> void:
	_lobby = lobby
	_hosting = hosting
	lobby.left.connect(_on_lobby_left.bind(lobby))


func _close_lobby() -> void:
	var lobby: Object = _lobby
	_lobby = null
	code = ""
	if lobby == null:
		return
	lobby.left.disconnect(_on_lobby_left)
	if _hosting:
		await lobby.destroy_async()
	else:
		await lobby.leave_async()
	closed.emit()


## A sala pode avisar que o host saiu antes de a conexão P2P perceber. Perder só
## a ligação com ela não encerra a partida, mas a sala deixa de ser nossa: o addon
## já a esqueceu e não há o que apagar.
func _on_lobby_left(reason: int, lobby: Object) -> void:
	if lobby != _lobby:
		return
	lobby.left.disconnect(_on_lobby_left)
	_lobby = null
	code = ""
	if not _hosting and reason in ENDED_BY_HOST:
		_session.host_gone()


func _version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))


## Só a etapa e o número de `EOS.Result`: nunca credencial nem código de sala.
func _failed(step: String, result: int) -> Failure:
	push_warning("Epic: falha ao %s (EOS.Result %d)" % [step, result])
	return failure_from(result)
