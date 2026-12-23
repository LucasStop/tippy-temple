extends GdUnitTestSuite

## A lista da sala. O caminho inteiro, com duas cópias do jogo, está em
## `tests/e2e/two_players.py` (sala do menu).


## Sem rede, o nó se comporta como o do anfitrião.
func _lobby() -> GameLobby:
	var lobby: GameLobby = auto_free(GameLobby.new())
	add_child(lobby)
	return lobby


func _looks(lobby: GameLobby) -> Array:
	return lobby.members.map(func(member: GameLobby.Member) -> int: return member.look)


func test_the_host_opens_a_room_with_himself_ready() -> void:
	var lobby: GameLobby = _lobby()
	assert_object(lobby.me()).is_null()
	lobby.open(4)
	assert_int(lobby.members.size()).is_equal(1)
	assert_bool(lobby.me().ready).is_true()
	assert_int(lobby.capacity).is_equal(4)


func test_each_one_keeps_the_character_and_who_leaves_frees_it() -> void:
	var lobby: GameLobby = _lobby()
	lobby.open(4)
	for id: int in [7, 8, 9]:
		lobby.add(id)
	assert_array(_looks(lobby)).is_equal([0, 1, 2, 3])
	lobby.remove(7)
	assert_array(_looks(lobby)).is_equal([0, 2, 3])
	lobby.add(10)
	assert_int(lobby.find(10).look).is_equal(1)


func test_the_nickname_from_outside_is_cleaned() -> void:
	var lobby: GameLobby = _lobby()
	lobby.open(4)
	lobby.introduce(" Ana\n\t")
	assert_str(lobby.me().nickname).is_equal("Ana")
	lobby._rename(1, "x".repeat(100000))
	assert_int(lobby.me().nickname.length()).is_equal(Options.NICKNAME_LENGTH)
	lobby._rename(99, "ninguém")
	assert_int(lobby.members.size()).is_equal(1)


func test_only_who_started_the_round_is_playing() -> void:
	var lobby: GameLobby = _lobby()
	lobby.open(4)
	lobby.add(7)
	lobby.begin([1], 3)
	lobby.add(8)
	assert_bool(lobby.me().playing).is_true()
	assert_bool(lobby.find(7).playing).is_false()
	assert_bool(lobby.find(8).playing).is_false()
	assert_bool(lobby.running).is_true()
	assert_int(lobby.total).is_equal(3)
	lobby.report(2)
	assert_int(lobby.delivered).is_equal(2)
	lobby.begin([1, 7], 3)
	assert_int(lobby.delivered).is_equal(0)


func test_changed_only_comes_with_a_change() -> void:
	var lobby: GameLobby = _lobby()
	lobby.open(4)
	var count: Array[int] = [0]
	lobby.changed.connect(func() -> void: count[0] += 1)
	lobby.report(0)
	lobby.mark_ready(1)
	lobby.introduce("")
	assert_int(count[0]).is_equal(0)
	lobby.introduce("Ana")
	assert_int(count[0]).is_equal(1)
	lobby.clear()
	assert_object(lobby.me()).is_null()
