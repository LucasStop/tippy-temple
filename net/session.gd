class_name Session
extends Node

## Sala da partida, sobre qualquer `MultiplayerPeer`. Aqui só o ENet é criado; a
## Epic (`eos.gd`) entrega o peer pronto em `host_peer` e `join_peer`, e o resto
## do jogo não muda.
##
## A entrada passa pela autenticação do `SceneMultiplayer`: só quem o host
## admite aparece em `peer_joined` (nos dois lados) e nos sinais do netfox.

signal peer_joined(id: int)
signal peer_left(id: int)
## Sai uma vez por sessão que `host` ou `join` abriu.
signal ended(reason: Reason)

enum Reason { LEFT, HOST_LEFT, CONNECT_FAILED, REFUSED }

const MAX_PLAYERS: int = 4
const PORT: int = 24565
## Vagas do transporte além da sala, para dar a recusa a quem sobra.
const SPARE_SLOTS: int = 4
## Silêncio até dar o outro lado por caído, em milissegundos. O ENet só confere o
## prazo ao retransmitir, dobrando a espera a cada vez: a queda é percebida em
## até cerca do dobro do máximo. Por isso 4 s, para caber nos 10 s da US-07.
const SILENCE_MIN_MS: int = 3000
const SILENCE_MAX_MS: int = 4000
const CONNECT_SECONDS: float = 8.0
const WELCOME: int = 1
const FULL: int = 0

## Com a porta trancada (partida em andamento) quem chega é recusado.
var locked: bool = false
## Lugares na sala, contando o host.
var capacity: int = MAX_PLAYERS

var _peer: MultiplayerPeer
## Ids admitidos pelo host, inclusive os que ainda terminam de entrar.
var _admitted: Dictionary[int, bool] = {}
var _connect_timer: Timer = Timer.new()


func _ready() -> void:
	_connect_timer.one_shot = true
	_connect_timer.timeout.connect(func() -> void: _end(Reason.CONNECT_FAILED, _peer))
	add_child(_connect_timer)
	var api: SceneMultiplayer = multiplayer as SceneMultiplayer
	api.allow_object_decoding = false
	api.peer_authenticating.connect(_on_authenticating)
	api.peer_authentication_failed.connect(_on_authentication_failed)
	api.peer_connected.connect(_on_peer_connected)
	api.peer_disconnected.connect(_on_peer_disconnected)
	api.connected_to_server.connect(_on_connected)
	# Adiados: fechar o transporte no meio da leitura dele não é seguro.
	api.connection_failed.connect(_end_later.bind(Reason.CONNECT_FAILED))
	api.server_disconnected.connect(_end_later.bind(Reason.HOST_LEFT))


func _exit_tree() -> void:
	leave()


func host(port: int = PORT) -> Error:
	if _peer != null:
		return ERR_ALREADY_IN_USE
	return host_peer(_server(port))


func join(address: String, port: int = PORT) -> Error:
	if _peer != null:
		return ERR_ALREADY_IN_USE
	return join_peer(_client(address, port))


## Como `host`, com um servidor que outro transporte já abriu.
func host_peer(peer: MultiplayerPeer) -> Error:
	if _peer != null:
		return ERR_ALREADY_IN_USE
	return _open(peer)


## Como `join`, com um cliente que outro transporte já abriu.
func join_peer(peer: MultiplayerPeer) -> Error:
	if _peer != null:
		return ERR_ALREADY_IN_USE
	var error: Error = _open(peer)
	if error == OK:
		_limit_silence(1)
		_connect_timer.start(CONNECT_SECONDS)
	return error


func leave() -> void:
	_end(Reason.LEFT, _peer)


func is_open() -> bool:
	return _peer != null


## Para o transporte que sabe da saída do host antes da conexão.
func host_gone() -> void:
	_end_later(Reason.HOST_LEFT)


func _server(port: int) -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = peer.create_server(port, MAX_PLAYERS - 1 + SPARE_SLOTS)
	return peer if error == OK else null


func _client(address: String, port: int) -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	return peer if peer.create_client(address, port) == OK else null


## Sem isso, o ENet leva até 30 s para notar um processo morto. Outro transporte
## fica com o prazo dele.
func _limit_silence(id: int) -> void:
	var enet: ENetMultiplayerPeer = _peer as ENetMultiplayerPeer
	if enet != null:
		enet.get_peer(id).set_timeout(32, SILENCE_MIN_MS, SILENCE_MAX_MS)


func _open(peer: MultiplayerPeer) -> Error:
	if peer == null:
		return ERR_CANT_CREATE
	_peer = peer
	locked = false
	_admitted.clear()
	(multiplayer as SceneMultiplayer).auth_callback = _on_auth
	multiplayer.multiplayer_peer = peer
	return OK


func _end(reason: Reason, peer: MultiplayerPeer) -> void:
	# `peer` descarta um fim adiado de uma sessão que já acabou.
	if _peer == null or peer != _peer:
		return
	_peer = null
	_connect_timer.stop()
	(multiplayer as SceneMultiplayer).auth_callback = Callable()
	peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	ended.emit(reason)


func _end_later(reason: Reason) -> void:
	_end.call_deferred(reason, _peer)


func _on_authenticating(id: int) -> void:
	if not multiplayer.is_server():
		return
	_limit_silence(id)
	var api: SceneMultiplayer = multiplayer as SceneMultiplayer
	if locked or _admitted.size() >= capacity - 1:
		_refuse(id)
		return
	_admitted[id] = true
	api.send_auth(id, PackedByteArray([WELCOME]))


## Quem desliga é o recusado: desligar aqui perderia o aviso. Se ele não sair, o
## `auth_timeout` o derruba.
func _refuse(id: int) -> void:
	(multiplayer as SceneMultiplayer).send_auth(id, PackedByteArray([FULL]))


## O host oferece a vaga, o convidado confirma e só então o host o deixa entrar:
## a porta pode ter sido trancada no meio do caminho. Risco aceito: um cliente
## modificado, que atrase o próprio `complete_auth`, entra mesmo trancada.
func _on_auth(id: int, data: PackedByteArray) -> void:
	var api: SceneMultiplayer = multiplayer as SceneMultiplayer
	var welcome: bool = data.size() == 1 and data[0] == WELCOME
	if multiplayer.is_server():
		# Recusado que responde mesmo assim não está em `_admitted`.
		if not _admitted.has(id):
			return
		if locked:
			_admitted.erase(id)
			_refuse(id)
		else:
			api.complete_auth(id)
	elif id == 1 and welcome:
		api.send_auth(id, data)
		api.complete_auth(id)
	elif id == 1:
		_end_later(Reason.REFUSED)


func _on_authentication_failed(id: int) -> void:
	_admitted.erase(id)
	if not multiplayer.is_server():
		_end_later(Reason.CONNECT_FAILED)


func _on_connected() -> void:
	_connect_timer.stop()


func _on_peer_connected(id: int) -> void:
	peer_joined.emit(id)


func _on_peer_disconnected(id: int) -> void:
	_admitted.erase(id)
	# No convidado, a saída do host chega em `ended`.
	if multiplayer.is_server() or id != 1:
		peer_left.emit(id)
