class_name GameLobby
extends Node

## Quem está na sala, igual em todos os lados. O anfitrião é o dono da lista e a
## manda inteira a cada mudança; o convidado só pede o próprio apelido.

signal changed

const LOOKS: int = 4


class Member:
	extends RefCounted

	var id: int = 0
	## Vazio usa o nome do personagem.
	var nickname: String = ""
	## Personagem: 0 cartógrafa, 1 mergulhador, 2 cozinheira, 3 carteiro.
	var look: int = 0
	## Relógio acertado: pode entrar na próxima rodada.
	var ready: bool = false
	## Está na rodada atual.
	var playing: bool = false


## Em ordem de entrada. Vazia fora de sala.
var members: Array[Member] = []
## Relíquias da rodada atual, para quem espera sem ter o templo.
var delivered: int = 0
var total: int = 0
var capacity: int = 0
## Já houve o começo da primeira rodada desta sala.
var running: bool = false


func _init() -> void:
	# O RPC acha o nó pelo caminho, que precisa ser igual em todos.
	name = "Lobby"


func me() -> Member:
	return find(multiplayer.get_unique_id())


func find(id: int) -> Member:
	for member: Member in members:
		if member.id == id:
			return member
	return null


func clear() -> void:
	members.clear()
	delivered = 0
	total = 0
	capacity = 0
	running = false
	changed.emit()


## Do anfitrião, com a sala aberta.
func open(places: int) -> void:
	capacity = places
	add(1)
	mark_ready(1)


func add(id: int) -> void:
	if find(id) != null:
		return
	var member: Member = Member.new()
	member.id = id
	# Cada um fica com o mesmo personagem até sair, e quem sai libera o dele.
	var taken: Array = members.map(func(other: Member) -> int: return other.look)
	while member.look in taken and member.look < LOOKS - 1:
		member.look += 1
	members.append(member)
	_share()


func remove(id: int) -> void:
	var member: Member = find(id)
	if member != null:
		members.erase(member)
		_share()


func mark_ready(id: int) -> void:
	var member: Member = find(id)
	if member != null and not member.ready:
		member.ready = true
		_share()


func begin(ids: PackedInt32Array, relics: int) -> void:
	running = true
	delivered = 0
	total = relics
	for member: Member in members:
		member.playing = ids.has(member.id)
	_share()


func report(relics: int) -> void:
	if relics != delivered:
		delivered = relics
		_share()


## Diz à sala o apelido de quem joga aqui.
func introduce(nickname: String) -> void:
	if multiplayer.is_server():
		_rename(1, nickname)
	else:
		_ask_name.rpc_id(1, nickname)


@rpc("any_peer", "call_remote", "reliable")
func _ask_name(nickname: String) -> void:
	if multiplayer.is_server():
		_rename(multiplayer.get_remote_sender_id(), nickname)


func _rename(id: int, nickname: String) -> void:
	var member: Member = find(id)
	# Vem de fora: corta antes de limpar, para um texto enorme não travar o jogo.
	var clean: String = Options.clean_nickname(nickname.left(Options.NICKNAME_LENGTH * 4))
	if member != null and member.nickname != clean:
		member.nickname = clean
		_share()


func _share() -> void:
	if multiplayer.is_server():
		var rows: Array[Array] = []
		for member: Member in members:
			rows.append([member.id, member.nickname, member.look, member.ready, member.playing])
		for peer: int in multiplayer.get_peers():
			_receive.rpc_id(peer, rows, [delivered, total, capacity], running)
	changed.emit()


@rpc("authority", "call_remote", "reliable")
func _receive(rows: Array, numbers: PackedInt32Array, is_running: bool) -> void:
	members.clear()
	for row: Array in rows:
		var member: Member = Member.new()
		member.id = row[0]
		member.nickname = Options.clean_nickname(row[1])
		member.look = posmod(row[2], LOOKS)
		member.ready = row[3]
		member.playing = row[4]
		members.append(member)
	delivered = numbers[0]
	total = numbers[1]
	capacity = numbers[2]
	running = is_running
	changed.emit()
