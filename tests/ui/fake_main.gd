extends Node

## Dublê de `Main` para a interface: só o que as telas usam. Os testes e as
## capturas preenchem os campos e emitem os sinais.

signal failed(failure: EosRoom.Failure)
signal ended(reason: Session.Reason)
signal round_started(round_number: int)
signal round_ended(result: MatchRules.Result, gold: int)

## Um `FakeArena` ou um templo de verdade.
var arena: Object
var sound: TempleSound
var pings: FakePings = FakePings.new()
var view: PixelView
var menus_opened: int = 0
var lobby: FakeLobby = FakeLobby.new()
## As chamadas que as telas fizeram, como `[método, argumento]`.
var calls: Array[Array] = []
var code: String = ""


## Uma lista preenchida à mão, em que "eu" pode ser qualquer um.
class FakeLobby:
	extends GameLobby
	var my_id: int = 1

	func me() -> GameLobby.Member:
		return find(my_id)

	func put(
		id: int, nickname: String, look: int, is_ready: bool = true, playing: bool = false
	) -> void:
		var member: GameLobby.Member = GameLobby.Member.new()
		member.id = id
		member.nickname = nickname
		member.look = look
		member.ready = is_ready
		member.playing = playing
		members.append(member)


class FakeArena:
	extends RefCounted
	var result: MatchRules.Result = MatchRules.Result.NONE
	var gold: int = 0


class FakePings:
	extends RefCounted
	signal pinged(id: int)
	var spots: Dictionary[int, Vector3] = {}


func _ready() -> void:
	add_child(lobby)


func open_menu() -> void:
	menus_opened += 1
	arena = null
	code = ""
	lobby.clear()


func create_room(players: int) -> void:
	calls.append([&"create_room", players])


func join_room(typed: String) -> void:
	calls.append([&"join_room", typed])


func room_code() -> String:
	return code


func can_start() -> bool:
	var ready: Array = lobby.members.filter(
		func(member: GameLobby.Member) -> bool: return member.ready
	)
	return lobby.my_id == 1 and ready.size() >= 2


func start_match() -> void:
	calls.append([&"start_match", null])


func set_nickname(text: String) -> void:
	calls.append([&"set_nickname", text])
