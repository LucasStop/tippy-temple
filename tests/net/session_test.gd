# gdlint: disable=max-public-methods
extends GdUnitTestSuite

## Sala de verdade em 127.0.0.1: host e convidados no mesmo processo, cada um
## com a própria API multiplayer.

const WAIT_MS: int = 10000

var _port: int
var _count: int = 0
var _log: Dictionary[Session, Array] = {}


func before_test() -> void:
	_log.clear()
	var probe: PacketPeerUDP = PacketPeerUDP.new()
	probe.bind(0)
	_port = probe.get_local_port()
	probe.close()


func after_test() -> void:
	for session: Session in _log.keys():
		var branch: Node = session.get_parent()
		var path: NodePath = branch.get_path()
		branch.free()
		get_tree().set_multiplayer(null, path)


func _session(api: SceneMultiplayer = SceneMultiplayer.new()) -> Session:
	var branch: Node = Node.new()
	_count += 1
	branch.name = "Branch%d" % _count
	add_child(branch)
	get_tree().set_multiplayer(api, branch.get_path())
	var session: Session = Session.new()
	branch.add_child(session)
	var events: Array = []
	_log[session] = events
	session.peer_joined.connect(func(id: int) -> void: events.append(["joined", id]))
	session.peer_left.connect(func(id: int) -> void: events.append(["left", id]))
	session.ended.connect(func(reason: Session.Reason) -> void: events.append(["ended", reason]))
	return session


func _host() -> Session:
	var session: Session = _session()
	assert_int(session.host(_port)).is_equal(OK)
	return session


func _guest() -> Session:
	var session: Session = _session()
	assert_int(session.join("127.0.0.1", _port)).is_equal(OK)
	return session


func _id(session: Session) -> int:
	return session.multiplayer.get_unique_id()


func _until(condition: Callable) -> void:
	var limit: int = Time.get_ticks_msec() + WAIT_MS
	while not condition.call() and Time.get_ticks_msec() < limit:
		await get_tree().process_frame
	assert_bool(condition.call()).is_true()


func _saw(session: Session, event: Array) -> void:
	await _until(func() -> bool: return _log[session].has(event))


func _ended(session: Session) -> Array:
	return _log[session].filter(func(event: Array) -> bool: return event[0] == "ended")


func test_both_sides_see_the_join_and_the_guest_leaving() -> void:
	var host: Session = _host()
	var guest: Session = _guest()
	var id: int = _id(guest)
	await _saw(host, ["joined", id])
	await _saw(guest, ["joined", 1])
	guest.leave()
	await _saw(host, ["left", id])
	assert_array(_ended(guest)).is_equal([["ended", Session.Reason.LEFT]])
	assert_array(_ended(host)).is_empty()
	assert_bool(guest.multiplayer.multiplayer_peer is OfflineMultiplayerPeer).is_true()


func test_guest_learns_that_the_host_left() -> void:
	var host: Session = _host()
	var guest: Session = _guest()
	await _saw(guest, ["joined", 1])
	host.leave()
	await _saw(guest, ["ended", Session.Reason.HOST_LEFT])
	assert_array(_ended(guest)).has_size(1)
	assert_array(_ended(host)).is_equal([["ended", Session.Reason.LEFT]])
	assert_array(_log[guest]).not_contains([["left", 1]])


## Processo morto não se despede, e o transporte pode demorar a notar.
## Por WebSocket porque nele, como na Epic, não vale o prazo que damos ao ENet.
func test_a_silent_host_is_given_up_with_time_to_spare() -> void:
	var port: int = 24800 + OS.get_process_id() % 100
	var server: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	assert_int(server.create_server(port, "127.0.0.1")).is_equal(OK)
	var client: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	assert_int(client.create_client("ws://127.0.0.1:%d" % port)).is_equal(OK)
	var host: Session = _session()
	var guest: Session = _session()
	assert_int(host.host_peer(server)).is_equal(OK)
	assert_int(guest.join_peer(client)).is_equal(OK)
	await _saw(guest, ["joined", 1])
	var from: int = Time.get_ticks_msec()
	host.set_process(false)
	await _saw(guest, ["ended", Session.Reason.HOST_LEFT])
	assert_int(Time.get_ticks_msec() - from).is_between(3500, 7500)
	assert_array(_ended(guest)).has_size(1)


func test_a_silent_guest_leaves_and_the_others_stay() -> void:
	var host: Session = _host()
	host.capacity = 3
	var silent: Session = _guest()
	var other: Session = _guest()
	var id: int = _id(silent)
	await _saw(other, ["joined", id])
	silent.set_process(false)
	await _saw(host, ["left", id])
	await _saw(other, ["left", id])
	# Quem dá sinal passa do prazo sem cair.
	await get_tree().create_timer(1.5).timeout
	assert_array(_ended(other)).is_empty()
	assert_array(_log[host]).not_contains([["left", _id(other)]])
	assert_int(_log[host].count(["left", id])).is_equal(1)
	assert_int(_log[other].count(["left", id])).is_equal(1)
	# A vaga volta a valer.
	var late: Session = _guest()
	await _saw(host, ["joined", _id(late)])


func test_nobody_listening_is_a_failed_connection() -> void:
	var guest: Session = _guest()
	var from: int = Time.get_ticks_msec()
	await _saw(guest, ["ended", Session.Reason.CONNECT_FAILED])
	assert_int(Time.get_ticks_msec() - from).is_less_equal(9000)
	assert_array(_ended(guest)).has_size(1)
	assert_int(guest.join("127.0.0.1", _port)).is_equal(OK)


func test_leaving_while_connecting_is_leaving() -> void:
	var guest: Session = _guest()
	guest.leave()
	guest.leave()
	await get_tree().process_frame
	assert_array(_log[guest]).is_equal([["ended", Session.Reason.LEFT]])


func test_locked_room_refuses_and_unlocked_room_accepts() -> void:
	var host: Session = _host()
	host.locked = true
	var late: Session = _guest()
	await _saw(late, ["ended", Session.Reason.REFUSED])
	assert_array(_log[late]).is_equal([["ended", Session.Reason.REFUSED]])
	assert_array(_log[host]).is_empty()
	host.locked = false
	assert_int(late.join("127.0.0.1", _port)).is_equal(OK)
	await _saw(host, ["joined", _id(late)])


## A partida pode começar com alguém no meio da entrada.
func test_locking_during_the_handshake_refuses() -> void:
	var host: Session = _host()
	(host.multiplayer as SceneMultiplayer).peer_authenticating.connect(
		func(_new_id: int) -> void: host.locked = true
	)
	var late: Session = _guest()
	await _saw(late, ["ended", Session.Reason.REFUSED])
	assert_array(_log[late]).is_equal([["ended", Session.Reason.REFUSED]])
	assert_array(_log[host]).is_empty()


func test_fifth_player_is_refused_and_the_four_stay() -> void:
	var host: Session = _host()
	var guests: Array[Session] = [_guest(), _guest(), _guest()]
	for guest: Session in guests:
		await _saw(host, ["joined", _id(guest)])
	var fifth: Session = _guest()
	await _saw(fifth, ["ended", Session.Reason.REFUSED])
	assert_array(host.multiplayer.get_peers()).has_size(3)
	assert_array(_log[host]).has_size(3)
	for guest: Session in guests:
		assert_array(_ended(guest)).is_empty()
	# A vaga de quem sai volta a valer.
	var gone: int = _id(guests[0])
	guests[0].leave()
	await _saw(host, ["left", gone])
	assert_int(fifth.join("127.0.0.1", _port)).is_equal(OK)
	await _saw(host, ["joined", _id(fifth)])


func test_two_arrivals_at_once_cannot_take_the_same_seat() -> void:
	var host: Session = _host()
	var guests: Array[Session] = []
	for _index: int in 5:
		guests.append(_guest())
	var refused: Callable = func() -> int:
		var count: int = 0
		for guest: Session in guests:
			count += 1 if _ended(guest) == [["ended", Session.Reason.REFUSED]] else 0
		return count
	await _until(func() -> bool: return refused.call() == 2 and _log[host].size() == 3)
	assert_array(host.multiplayer.get_peers()).has_size(3)


func test_busy_port_and_second_session_are_errors() -> void:
	var host: Session = _host()
	assert_int(host.host(_port)).is_equal(ERR_ALREADY_IN_USE)
	var other: Session = _session()
	assert_int(other.host(_port)).is_equal(ERR_CANT_CREATE)
	assert_array(_log[other]).is_empty()
	host.leave()
	assert_int(host.host(_port)).is_equal(OK)


func test_ending_stops_the_connect_timer() -> void:
	var guest: Session = _guest()
	guest.leave()
	assert_int(guest.host(_port)).is_equal(OK)
	assert_bool(guest._connect_timer.is_stopped()).is_true()


func test_a_reopened_room_is_unlocked() -> void:
	var host: Session = _host()
	host.locked = true
	host.leave()
	assert_int(host.host(_port)).is_equal(OK)
	assert_bool(host.locked).is_false()


func test_rehosting_a_full_room_frees_the_seats() -> void:
	var host: Session = _host()
	for guest: Session in [_guest(), _guest(), _guest()]:
		await _saw(host, ["joined", _id(guest)])
	host.leave()
	assert_int(host.host(_port)).is_equal(OK)
	var again: Session = _guest()
	await _saw(again, ["joined", 1])


## O fim adiado da sessão velha não derruba a que o mesmo quadro abriu.
func test_rejoining_when_the_host_leaves_keeps_the_new_session() -> void:
	var host: Session = _host()
	var guest: Session = _guest()
	await _saw(guest, ["joined", 1])
	var rejoined: Array[Error] = []
	guest.multiplayer.server_disconnected.connect(
		func() -> void:
			guest.leave()
			rejoined.append(guest.join("127.0.0.1", _port)),
		CONNECT_ONE_SHOT
	)
	host.leave()
	await _until(func() -> bool: return not rejoined.is_empty())
	for _frame: int in 3:
		await get_tree().process_frame
	assert_array(_ended(guest)).is_equal([["ended", Session.Reason.LEFT]])
	assert_bool(guest.multiplayer.multiplayer_peer is OfflineMultiplayerPeer).is_false()


func test_giving_up_during_the_handshake_frees_the_seat() -> void:
	var host: Session = _host()
	var api: SceneMultiplayer = host.multiplayer as SceneMultiplayer
	var quitter: Session = _guest()
	var failed: Array[int] = []
	api.peer_authentication_failed.connect(func(id: int) -> void: failed.append(id))
	api.peer_authenticating.connect(
		func(_new_id: int) -> void: quitter.leave.call_deferred(), CONNECT_ONE_SHOT
	)
	await _until(func() -> bool: return not failed.is_empty())
	for guest: Session in [_guest(), _guest(), _guest()]:
		await _saw(host, ["joined", _id(guest)])


func test_host_closing_during_the_handshake_is_noticed_at_once() -> void:
	var host: Session = _host()
	(host.multiplayer as SceneMultiplayer).peer_authenticating.connect(
		func(_new_id: int) -> void: host.leave.call_deferred()
	)
	var guest: Session = _guest()
	var from: int = Time.get_ticks_msec()
	await _saw(guest, ["ended", Session.Reason.CONNECT_FAILED])
	assert_int(Time.get_ticks_msec() - from).is_less(4000)


func test_objects_are_never_decoded() -> void:
	var api: SceneMultiplayer = SceneMultiplayer.new()
	api.allow_object_decoding = true
	_session(api)
	assert_bool(api.allow_object_decoding).is_false()


## O peer pronto de outro transporte (a Epic) passa pela mesma entrada.
func test_another_transport_uses_the_same_door() -> void:
	var port: int = 24700 + OS.get_process_id() % 100
	var server: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	assert_int(server.create_server(port, "127.0.0.1")).is_equal(OK)
	var client: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	assert_int(client.create_client("ws://127.0.0.1:%d" % port)).is_equal(OK)
	var host: Session = _session()
	var guest: Session = _session()
	assert_int(host.host_peer(server)).is_equal(OK)
	assert_int(host.host_peer(server)).is_equal(ERR_ALREADY_IN_USE)
	assert_int(guest.join_peer(client)).is_equal(OK)
	await _saw(guest, ["joined", 1])
	await _saw(host, ["joined", _id(guest)])
	guest.host_gone()
	await _saw(guest, ["ended", Session.Reason.HOST_LEFT])
	assert_bool(guest.is_open()).is_false()
	host.locked = true
	var late: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
	assert_int(late.create_client("ws://127.0.0.1:%d" % port)).is_equal(OK)
	assert_int(guest.join_peer(late)).is_equal(OK)
	await _saw(guest, ["ended", Session.Reason.REFUSED])


func test_a_transport_that_did_not_open_is_an_error() -> void:
	var session: Session = _session()
	assert_int(session.host_peer(null)).is_equal(ERR_CANT_CREATE)
	assert_int(session.join_peer(null)).is_equal(ERR_CANT_CREATE)
	assert_bool(session.is_open()).is_false()
