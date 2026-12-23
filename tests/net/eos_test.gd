extends GdUnitTestSuite

## O que não depende da Epic: código, erros, credenciais e a sala com um serviço
## de mentira. Nada aqui conecta. Com o addon baixado, confere também os nomes que
## `EosRoom` chama nele.

const FAKE_ENV: Dictionary = {
	"EOS_PRODUCT_ID": "produto",
	"EOS_SANDBOX_ID": "sandbox",
	"EOS_DEPLOYMENT_ID": "implantacao",
	"EOS_CLIENT_ID": "cliente",
	"EOS_CLIENT_SECRET": "segredo",
}

var _count: int = 0


class FakeLobby:
	extends RefCounted
	signal left(reason: int)
	signal go
	## Segura `destroy_async` até `go`.
	var wait: bool = false
	var owner_product_user_id: String = "dono"
	var open_slots: int = 3
	var version: String = str(ProjectSettings.get_setting("application/config/version"))
	var mine: bool = false
	var calls: Array[String] = []

	func get_attribute_value(key: String, default: Variant) -> Variant:
		return version if key == "version" else default

	func is_owner() -> bool:
		return mine

	func destroy_async() -> bool:
		calls.append("destroy")
		if wait:
			await go
		return true

	func leave_async() -> bool:
		calls.append("leave")
		return true


class FakeLobbies:
	extends RefCounted
	signal go
	## Segura `create_lobby_async` e `join_async` até `go`.
	var wait: bool = false
	## Dono que a sala passa a ter depois de entrar.
	var owner_after_join: String = "dono"
	var last_result: int = 0
	var lobby: FakeLobby = FakeLobby.new()
	var found: Array = [lobby]
	var settings: Dictionary = {}
	var filters: Array = []

	func create_lobby_async(wanted: Dictionary) -> Object:
		settings = wanted
		if wait:
			await go
		return lobby if last_result == 0 else null

	func search_by_attribute_async(wanted: Array) -> Array:
		filters = wanted
		return found

	func join_async(_target: Object) -> Object:
		if wait:
			await go
		lobby.owner_product_user_id = owner_after_join
		return lobby if last_result == 0 else null


class FakeRoom:
	extends EosRoom
	signal go
	var lobbies: FakeLobbies = FakeLobbies.new()
	var wait: bool = false
	var port: int = 0
	## O P2P não abre.
	var broken: bool = false
	## Dono a quem o convidado pediu a conexão.
	var called: String = ""

	func _sign_in(_relay_only: bool, _attempt_now: int) -> EosRoom.Failure:
		_lobbies = lobbies
		if wait:
			await go
		return Failure.NONE

	func _server_peer() -> MultiplayerPeer:
		if broken:
			return null
		var peer: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
		return peer if peer.create_server(port, "127.0.0.1") == OK else null

	func _client_peer(owner_id: String) -> MultiplayerPeer:
		called = owner_id
		if broken:
			return null
		var peer: WebSocketMultiplayerPeer = WebSocketMultiplayerPeer.new()
		return peer if peer.create_client("ws://127.0.0.1:%d" % port) == OK else null


## Faz as vezes dos quatro serviços do addon, para o `_sign_in` de verdade.
class FakeEpic:
	extends Node
	var last_result: int = 0
	var task_network_timeout_seconds: float = 0.0
	## Prazo que já valia quando a plataforma foi criada.
	var timeout_at_setup: float = 0.0
	var setups: int = 0
	var logins: int = 0
	var relays: Array[int] = []

	func is_ready() -> bool:
		return setups > 0

	func setup_eos_async(_credentials: Object) -> bool:
		setups += 1
		timeout_at_setup = task_network_timeout_seconds
		return true

	func is_logged_in() -> bool:
		return logins > 0

	func login_anonymous_async(_name: String) -> bool:
		logins += 1
		return true

	func set_relay_control(control: int) -> bool:
		relays.append(control)
		return true

	func create_lobby_async(_settings: Dictionary) -> Object:
		return null

	func search_by_attribute_async(_filters: Array) -> Array:
		return []


class SignInRoom:
	extends EosRoom
	var epic: FakeEpic

	func _service(_service_name: String, _script: String) -> Node:
		return epic

	func _platform_credentials(_values: Dictionary) -> Object:
		return RefCounted.new()


func _session() -> Session:
	var branch: Node = auto_free(Node.new())
	_count += 1
	branch.name = "Eos%d" % _count
	add_child(branch)
	get_tree().set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var session: Session = Session.new()
	branch.add_child(session)
	return session


func _room() -> FakeRoom:
	var session: Session = _session()
	var room: FakeRoom = FakeRoom.new(session, func() -> Dictionary: return {})
	room.port = 24710 + (OS.get_process_id() + _count) % 90
	session.add_sibling(room)
	return room


func _real_room(credentials: Dictionary, sdk: String) -> EosRoom:
	var session: Session = _session()
	var room: EosRoom = EosRoom.new(session, func() -> Dictionary: return credentials)
	room.sdk = sdk
	session.add_sibling(room)
	return room


func _ends(room: FakeRoom) -> Array:
	var reasons: Array = []
	room._session.ended.connect(func(reason: Session.Reason) -> void: reasons.append(reason))
	return reasons


func test_new_codes_have_no_ambiguous_letters() -> void:
	for i: int in 200:
		var code: String = EosRoom.new_code()
		assert_str(EosRoom.normalize_code(code)).is_equal(code)
		for letter: String in "01OIL":
			assert_str(code).not_contains(letter)


func test_typed_code_is_forgiving_and_checked() -> void:
	assert_str(EosRoom.normalize_code(" ab2-3 c \n")).is_equal("AB23C")
	for wrong: String in ["", "AB23", "AB23CD", "AB23O", "AB230", "AB23!"]:
		assert_str(EosRoom.normalize_code(wrong)).is_empty()


func test_epic_results_become_distinct_failures() -> void:
	for result: int in [1, 27, 41]:
		assert_int(EosRoom.failure_from(result)).is_equal(EosRoom.Failure.NO_INTERNET)
	# `NotFound` só é código errado ao entrar na sala.
	assert_int(EosRoom.failure_from(18)).is_equal(EosRoom.Failure.SERVICE)
	assert_int(EosRoom.failure_from(9004)).is_equal(EosRoom.Failure.ROOM_FULL)
	assert_int(EosRoom.failure_from(43)).is_equal(EosRoom.Failure.SERVICE)


func test_credentials_need_every_key_and_the_environment_wins() -> void:
	var none: Callable = func(_key: String) -> String: return ""
	var env: Callable = func(key: String) -> String: return FAKE_ENV.get(key, "")
	var missing: String = "user://no_credentials.gd"
	assert_dict(EosRoom.load_credentials(none, missing)).is_empty()
	assert_dict(EosRoom.load_credentials(env, missing)).is_equal(FAKE_ENV)
	# O `user://` é o mesmo em todos os worktrees.
	var path: String = "user://credentials_%d.gd" % OS.get_process_id()
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("extends RefCounted\nconst VALUES := %s\n" % JSON.stringify(FAKE_ENV))
	file.close()
	assert_dict(EosRoom.load_credentials(none, path)).is_equal(FAKE_ENV)
	var other: Callable = func(key: String) -> String:
		return "outro" if key == "EOS_CLIENT_ID" else ""
	assert_str(EosRoom.load_credentials(other, path).EOS_CLIENT_ID).is_equal("outro")
	DirAccess.remove_absolute(path)
	var pasted: Callable = func(key: String) -> String:
		return " %s\n" % FAKE_ENV[key] if FAKE_ENV.has(key) else " "
	assert_dict(EosRoom.load_credentials(pasted, missing)).is_equal(FAKE_ENV)
	var partial: Callable = func(key: String) -> String:
		return "" if key == "EOS_CLIENT_SECRET" else FAKE_ENV.get(key, "")
	assert_dict(EosRoom.load_credentials(partial, missing)).is_empty()


func test_without_the_addon_or_credentials_nothing_starts() -> void:
	var no_addon: EosRoom = _real_room(FAKE_ENV, "SemAddon")
	assert_int(await no_addon.host()).is_equal(EosRoom.Failure.NO_ADDON)
	assert_int(await no_addon.join("AB23C")).is_equal(EosRoom.Failure.NO_ADDON)
	# Qualquer singleton que exista faz as vezes do SDK.
	var no_keys: EosRoom = _real_room({}, "OS")
	assert_int(await no_keys.host()).is_equal(EosRoom.Failure.NO_CREDENTIALS)
	assert_int(await no_keys.join("AB23C")).is_equal(EosRoom.Failure.NO_CREDENTIALS)
	assert_int(await no_keys.join("nada disso")).is_equal(EosRoom.Failure.WRONG_CODE)


func test_host_opens_a_room_for_four_and_leaving_destroys_it() -> void:
	var room: FakeRoom = _room()
	assert_int(await room.host()).is_equal(EosRoom.Failure.NONE)
	assert_bool(room._session.is_open()).is_true()
	assert_str(EosRoom.normalize_code(room.code)).is_equal(room.code)
	assert_str(room.lobbies.settings.attributes.code).is_equal(room.code)
	assert_int(room.lobbies.settings.max_players).is_equal(4)
	assert_str(room.lobbies.settings.bucket_id).is_equal(EosRoom.ROOM)
	assert_str(room.lobbies.settings.attributes.version).is_equal(room._version())
	assert_bool(room.lobbies.settings.allow_host_migration).is_false()
	assert_int(await room.host()).is_equal(EosRoom.Failure.BUSY)
	room.leave()
	assert_array(room.lobbies.lobby.calls).is_equal(["destroy"])
	assert_str(room.code).is_empty()
	assert_int(await room.host()).is_equal(EosRoom.Failure.NONE)
	# A sessão que acaba por fora também apaga a sala.
	room._session.leave()
	assert_array(room.lobbies.lobby.calls).is_equal(["destroy", "destroy"])


func test_each_reason_not_to_join_is_told_apart() -> void:
	var room: FakeRoom = _room()
	var lobby: FakeLobby = room.lobbies.lobby
	room.lobbies.found = []
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.WRONG_CODE)
	room.lobbies.last_result = 1
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.NO_INTERNET)
	room.lobbies.found = [lobby]
	room.lobbies.last_result = 9004
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.ROOM_FULL)
	room.lobbies.last_result = 0
	lobby.open_slots = 0
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.ROOM_FULL)
	lobby.open_slots = 1
	lobby.mine = true
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.SAME_PLAYER)
	lobby.version = "0.0.1"
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.OLD_VERSION)
	assert_bool(room._session.is_open()).is_false()
	assert_array(lobby.calls).is_empty()


func test_guest_leaves_the_room_and_learns_when_it_is_destroyed() -> void:
	var room: FakeRoom = _room()
	var reasons: Array = _ends(room)
	assert_int(await room.join("ab23c")).is_equal(EosRoom.Failure.NONE)
	assert_str(room.code).is_equal("AB23C")
	assert_array(room.lobbies.filters).is_equal(
		[{key = "bucket", value = EosRoom.ROOM}, {key = "code", value = "AB23C"}]
	)
	assert_str(room.called).is_equal("dono")
	room.leave()
	assert_array(room.lobbies.lobby.calls).is_equal(["leave"])
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.NONE)
	# 2 é `HLobby.LeaveReason.DESTROYED`.
	room.lobbies.lobby.left.emit(2)
	await get_tree().process_frame
	assert_array(reasons).is_equal([Session.Reason.LEFT, Session.Reason.HOST_LEFT])
	# A sala que acabou já não é nossa: não há de que sair.
	assert_array(room.lobbies.lobby.calls).is_equal(["leave"])


## 1 é `KICKED` e 3 é `DISCONNECTED`, de `HLobby.LeaveReason`.
func test_losing_only_the_lobby_keeps_the_match() -> void:
	for guest: bool in [false, true]:
		var room: FakeRoom = _room()
		var reasons: Array = _ends(room)
		if guest:
			await room.join("AB23C")
		else:
			await room.host()
		room.lobbies.lobby.left.emit(3)
		await get_tree().process_frame
		assert_bool(room._session.is_open()).is_true()
		assert_str(room.code).is_empty()
		room.leave()
		assert_array(reasons).is_equal([Session.Reason.LEFT])
		assert_array(room.lobbies.lobby.calls).is_empty()
	var kicked: FakeRoom = _room()
	var reasons: Array = _ends(kicked)
	await kicked.join("AB23C")
	kicked.lobbies.lobby.left.emit(1)
	await get_tree().process_frame
	assert_array(reasons).is_equal([Session.Reason.HOST_LEFT])


func test_a_transport_that_does_not_open_closes_the_room() -> void:
	var room: FakeRoom = _room()
	room.broken = true
	assert_int(await room.host()).is_equal(EosRoom.Failure.SERVICE)
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.SERVICE)
	assert_array(room.lobbies.lobby.calls).is_equal(["destroy", "leave"])
	assert_str(room.code).is_empty()


func test_not_found_is_a_wrong_code_only_when_entering() -> void:
	var room: FakeRoom = _room()
	room.lobbies.last_result = 18
	assert_int(await room.host()).is_equal(EosRoom.Failure.SERVICE)
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.WRONG_CODE)


func test_removing_the_room_closes_it() -> void:
	var room: FakeRoom = _room()
	var session: Session = room._session
	var lobby: FakeLobby = room.lobbies.lobby
	await room.host()
	room.free()
	assert_array(lobby.calls).is_equal(["destroy"])
	assert_bool(session.is_open()).is_false()


func test_signing_in_logs_in_once_and_sets_the_relay_every_time() -> void:
	var epic: FakeEpic = auto_free(FakeEpic.new())
	var session: Session = _session()
	var room: SignInRoom = SignInRoom.new(session, func() -> Dictionary: return FAKE_ENV)
	room.sdk = "OS"
	room.epic = epic
	session.add_sibling(room)
	await room.host(true)
	await room.host()
	await room.join("AB23C", true)
	await room.join("AB23C")
	var forced: int = EosRoom.FORCE_RELAYS
	var allowed: int = EosRoom.ALLOW_RELAYS
	assert_array(epic.relays).is_equal([forced, allowed, forced, allowed])
	assert_int(epic.setups).is_equal(1)
	assert_int(epic.logins).is_equal(1)
	assert_float(epic.timeout_at_setup).is_equal(EosRoom.NETWORK_SECONDS)


func test_leaving_while_signing_in_cancels() -> void:
	var room: FakeRoom = _room()
	room.wait = true
	var results: Array = []
	var attempt: Callable = func() -> void: results.append(await room.host())
	attempt.call()
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.BUSY)
	room.leave()
	room.go.emit()
	assert_array(results).is_equal([EosRoom.Failure.CANCELED])
	assert_bool(room.lobbies.settings.is_empty()).is_true()
	assert_bool(room._session.is_open()).is_false()


## A retransmissão vale para o jogo inteiro: a sala abandonada desfaria a escolha
## de esconder o IP feita pela sala seguinte.
func test_a_given_up_room_does_not_touch_the_relay() -> void:
	var epic: FakeEpic = auto_free(FakeEpic.new())
	var session: Session = _session()
	var room: SignInRoom = SignInRoom.new(session, func() -> Dictionary: return FAKE_ENV)
	room.sdk = "OS"
	room.epic = epic
	session.add_sibling(room)
	var results: Array = []
	var host: Callable = func() -> void: results.append(await room.host())
	host.call()
	room.leave()
	for _frame: int in 3:
		await get_tree().process_frame
	assert_array(results).is_equal([EosRoom.Failure.CANCELED])
	assert_array(epic.relays).is_empty()


func test_a_room_without_owner_is_never_entered() -> void:
	var room: FakeRoom = _room()
	room.lobbies.lobby.owner_product_user_id = ""
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.WRONG_CODE)
	assert_array(room.lobbies.lobby.calls).is_empty()
	room.lobbies.lobby.owner_product_user_id = "dono"
	room.lobbies.owner_after_join = ""
	assert_int(await room.join("AB23C")).is_equal(EosRoom.Failure.WRONG_CODE)
	assert_array(room.lobbies.lobby.calls).is_equal(["leave"])
	assert_bool(room._session.is_open()).is_false()


## Sem isto ficaria na Epic uma sala sem ninguém cuidando.
func test_cancelling_while_the_lobby_answers_closes_it() -> void:
	var room: FakeRoom = _room()
	room.lobbies.wait = true
	var results: Array = []
	var host: Callable = func() -> void: results.append(await room.host())
	var join: Callable = func() -> void: results.append(await room.join("AB23C"))
	host.call()
	room.leave()
	room.lobbies.go.emit()
	join.call()
	room.leave()
	room.lobbies.go.emit()
	assert_array(results).is_equal([EosRoom.Failure.CANCELED, EosRoom.Failure.CANCELED])
	assert_array(room.lobbies.lobby.calls).is_equal(["destroy", "leave"])
	assert_bool(room._session.is_open()).is_false()
	# Cancelada, a tentativa não conta o erro que veio depois.
	room.lobbies.last_result = 1
	results.clear()
	for attempt: Callable in [host, join]:
		attempt.call()
		room.leave()
		room.lobbies.go.emit()
	assert_array(results).is_equal([EosRoom.Failure.CANCELED, EosRoom.Failure.CANCELED])


## As chamadas ao addon são pelo nome: sem isto, um nome errado só apareceria com
## as chaves. Não cria a plataforma, então nada sai do computador.
func test_names_called_in_the_addon_exist() -> void:
	if not Engine.has_singleton("IEOS"):
		return
	var room: EosRoom = _real_room({}, "IEOS")
	var services: Dictionary = {
		"EOSGRuntime": ["runtime.gd", []],
		"HPlatform": ["heos/hplatform.gd", ["is_ready", "setup_eos_async"]],
		"HAuth": ["heos/hauth.gd", ["is_logged_in", "login_anonymous_async"]],
		"HLobbies":
		[
			"heos/hlobbies.gd",
			["create_lobby_async", "search_by_attribute_async", "join_async"],
		],
		"HP2P": ["heos/hp2p.gd", ["set_relay_control"]],
	}
	var nodes: Array[Node] = []
	for service: String in services:
		var node: Node = room._service(service, services[service][0])
		nodes.append(node)
		for method: String in services[service][1]:
			assert_bool(node.has_method(method)).override_failure_message(method).is_true()
	await get_tree().process_frame
	assert_bool(nodes[1].is_ready()).is_false()
	assert_bool("task_network_timeout_seconds" in nodes[1]).is_true()
	var lobby: Object = load(EosRoom.ADDON + "heos/hlobby.gd").new()
	for method: String in ["get_attribute_value", "is_owner", "destroy_async", "leave_async"]:
		assert_bool(lobby.has_method(method)).override_failure_message(method).is_true()
	for property: String in ["open_slots", "owner_product_user_id"]:
		assert_bool(property in lobby).override_failure_message(property).is_true()
	assert_bool(lobby.has_signal("left")).is_true()
	_check_values(nodes[3])
	for method: String in ["create_server", "create_client"]:
		assert_bool(ClassDB.class_has_method("EOSGMultiplayerPeer", method)).is_true()
	for node: Node in nodes:
		node.free()


func _check_values(lobbies: Node) -> void:
	var fake: FakeRoom = _room()
	await fake.host()
	assert_object(lobbies._lobby_options_from_settings(fake.lobbies.settings)).is_not_null()
	fake.leave()
	var eos: Variant = load(EosRoom.ADDON + "eos.gd")
	assert_array(EosRoom.OFFLINE_RESULTS).is_equal(
		[eos.Result.NoConnection, eos.Result.TimedOut, eos.Result.NetworkDisconnected]
	)
	assert_int(EosRoom.NOT_FOUND).is_equal(eos.Result.NotFound)
	assert_int(EosRoom.TOO_MANY_PLAYERS).is_equal(eos.Result.LobbyTooManyPlayers)
	assert_int(EosRoom.ALLOW_RELAYS).is_equal(eos.P2P.RelayControl.AllowRelays)
	assert_int(EosRoom.FORCE_RELAYS).is_equal(eos.P2P.RelayControl.ForceRelays)
	assert_str(eos.Lobby.SEARCH_BUCKET_ID).is_equal("bucket")
	var hlobby: Variant = load(EosRoom.ADDON + "heos/hlobby.gd")
	assert_array(EosRoom.ENDED_BY_HOST).is_equal(
		[hlobby.LeaveReason.KICKED, hlobby.LeaveReason.DESTROYED]
	)
	assert_int(hlobby.LeaveReason.DISCONNECTED).is_equal(3)
	var keys: Object = fake._platform_credentials(FAKE_ENV)
	for key: String in FAKE_ENV:
		assert_str(keys.get(key.trim_prefix("EOS_").to_lower())).is_equal(FAKE_ENV[key])


## Uma sala parada é liberada depois do prazo; com pedido no ar, o nó precisa
## ficar para receber a resposta e apagar a sala.
func test_a_room_left_behind_lives_until_epic_answers() -> void:
	var scene: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Main = scene_runner(scene).scene() as Main
	var idle: FakeRoom = _room()
	assert_int(await idle.host()).is_equal(EosRoom.Failure.NONE)
	var busy: FakeRoom = _room()
	busy.lobbies.wait = true
	busy.host()
	for room: FakeRoom in [idle, busy]:
		main.room = room
		main.leave()
		assert_object(main.room).is_null()
	await get_tree().create_timer(Main.CLOSE_SECONDS + 0.2).timeout
	assert_bool(is_instance_valid(idle)).is_false()
	assert_bool(is_instance_valid(busy)).is_true()
	busy.lobbies.go.emit()
	assert_array(busy.lobbies.lobby.calls).is_equal(["destroy"])


func test_closing_the_window_waits_for_epic_to_delete_the_room() -> void:
	var scene: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Main = scene_runner(scene).scene() as Main
	var room: FakeRoom = _room()
	main.room = room
	var quits: Array = []
	var quit: Callable = func() -> void: quits.append(true)
	# Sem sala não há o que esperar.
	main._close_room(quit)
	assert_array(quits).has_size(1)
	assert_int(await room.host()).is_equal(EosRoom.Failure.NONE)
	room.lobbies.lobby.wait = true
	main._close_room(quit)
	assert_array(room.lobbies.lobby.calls).is_equal(["destroy"])
	assert_array(quits).has_size(1)
	room.lobbies.lobby.go.emit()
	assert_array(quits).has_size(2)
	main.room = null
