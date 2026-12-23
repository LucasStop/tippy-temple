extends GdUnitTestSuite

## O projeto abre: a cena principal existe e entra na árvore sem erro.

var _real: String = Options.path


## A cena carrega as opções; as de quem joga não podem mudar o teste.
func before() -> void:
	Options.path = create_temp_dir("main") + "/options.cfg"


func after() -> void:
	Options.path = _real


func test_main_scene_opens() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var runner: GdUnitSceneRunner = scene_runner(path)
	await runner.simulate_frames(2)
	assert_object(runner.scene()).is_not_null()


func test_opening_the_game_applies_the_saved_options() -> void:
	var saved: Options = Options.new()
	saved.volume_music = 0.25
	Controls.register()
	assert_int(saved.save()).is_equal(OK)
	Options.current.volume_music = 1.0
	scene_runner(ProjectSettings.get_setting("application/run/main_scene"))
	var music: int = AudioServer.get_bus_index(&"Music")
	var applied: float = AudioServer.get_bus_volume_linear(music)
	DirAccess.remove_absolute(Options.path)
	Options.current.load_file()
	assert_float(applied).is_equal_approx(0.25, 0.001)


func after_test() -> void:
	NetworkTime.stop()


func test_who_leaves_is_out_of_this_round_and_of_a_late_one() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Main = scene_runner(path).scene() as Main
	main.start_round([1, 7, 8], 2)
	main._on_player_left(7)
	assert_array(_ids(main)).contains_exactly([1, 8])
	main.start_round([1, 7, 8], 3)
	assert_array(_ids(main)).contains_exactly([1, 8])


func test_every_room_failure_has_a_message() -> void:
	for failure: EosRoom.Failure in EosRoom.Failure.values():
		if failure != EosRoom.Failure.NONE:
			assert_dict(Main.FAILURES).contains_keys([failure])


func test_a_failed_online_room_stays_on_the_title() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var runner: GdUnitSceneRunner = scene_runner(path)
	var main: Main = runner.scene() as Main
	main.ui.free()
	main._open_room({"--online": "nada disso"})
	await _until(func() -> bool: return main.closed >= 0)
	assert_int(main.closed).is_equal(Session.Reason.CONNECT_FAILED)
	assert_str(main._title).contains("WRONG_CODE")


## A travada do primeiro desenho tem de acontecer antes de haver sala.
func test_the_temple_is_drawn_before_the_room_opens() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var runner: GdUnitSceneRunner = scene_runner(path)
	var main: Main = runner.scene() as Main
	main.ui.free()
	main.leave()
	var before: int = main.view.world.get_child_count()
	main._open_room({"--join": ""})
	assert_object(main.session).is_null()
	assert_int(main.view.world.get_child_count()).is_equal(before + 1)
	await _until(func() -> bool: return main.session != null)
	assert_int(main.view.world.get_child_count()).is_equal(before)


func test_leaving_a_room_returns_to_the_start_and_another_one_opens() -> void:
	var main: Main = _main()
	var reasons: Array[Session.Reason] = []
	main.ended.connect(func(reason: Session.Reason) -> void: reasons.append(reason))
	var port: int = _free_port()
	for turn: int in 2:
		main.host_enet(port, 3)
		await _until(func() -> bool: return main.session != null and main.session.is_open())
		assert_object(main.arena).is_null()
		assert_int(main.session.capacity).is_equal(3)
		assert_bool(NetworkTime.after_client_sync.is_connected(main._on_room_changed)).is_true()
		main._on_player_left(7)
		main.leave()
		assert_object(main.session).is_null()
		assert_object(main.arena).is_null()
		assert_int(main.closed).is_equal(-1)
		assert_array(main._gone).is_empty()
		assert_bool(NetworkTime.after_client_sync.is_connected(main._on_room_changed)).is_false()
		assert_bool(NetworkTime.is_initial_sync_done()).is_false()
		assert_str(main.get_window().title).is_equal("Templo Torto")
	assert_array(reasons).is_empty()


## O netfox só percebe no quadro seguinte que a sala acabou.
func test_playing_alone_after_hosting_keeps_the_clock_running() -> void:
	var main: Main = _main()
	main.host_enet(_free_port())
	await _until(func() -> bool: return NetworkTime.is_initial_sync_done())
	main.play_alone()
	var from: int = NetworkTime.tick
	await _until(func() -> bool: return NetworkTime.tick > from + 5)
	assert_array(_ids(main)).contains_exactly([1])


func test_leaving_from_inside_the_round_start_keeps_the_clock_stopped() -> void:
	var main: Main = _main()
	main.round_started.connect(func(_number: int) -> void: main.leave(), CONNECT_ONE_SHOT)
	main.play_alone()
	for _frame: int in 10:
		await get_tree().process_frame
	assert_object(main.arena).is_null()
	assert_bool(NetworkTime.is_initial_sync_done()).is_false()
	assert_int(NetworkTime.tick).is_equal(0)


func test_every_round_of_a_room_is_announced() -> void:
	var main: Main = _main()
	var results: Array[MatchRules.Result] = []
	main.round_ended.connect(
		func(result: MatchRules.Result, _gold: int) -> void: results.append(result)
	)
	for turn: int in 2:
		main.start_round([1], turn + 1)
		# Nas regras: o templo copia o resultado delas a cada passo.
		main.arena.rules.result = MatchRules.Result.VICTORY
		await _until(func() -> bool: return results.size() > turn)
	assert_array(results).has_size(2)


## Um quadro mais longo que a espera entre rodadas não pode engolir o anúncio.
func test_a_long_frame_still_announces_the_round() -> void:
	var main: Main = _main()
	var results: Array[MatchRules.Result] = []
	main.round_ended.connect(
		func(result: MatchRules.Result, _gold: int) -> void: results.append(result)
	)
	main.arena.result = MatchRules.Result.DEFEAT
	main._process(60.0)
	assert_array(results).contains_exactly([MatchRules.Result.DEFEAT])
	assert_int(main._round).is_equal(2)


## Sair com o convidado ainda na sala: o netfox não o vê partir.
func test_hosting_again_after_leaving_a_guest_behind() -> void:
	var main: Main = _main()
	var branch: Node = auto_free(Node.new())
	add_child(branch)
	get_tree().set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var guest: Session = Session.new()
	branch.add_child(guest)
	var port: int = _free_port()
	main.host_enet(port, 3)
	await _until(func() -> bool: return main.session != null and main.session.is_open())
	assert_int(guest.join("127.0.0.1", port)).is_equal(OK)
	await _until(func() -> bool: return not main.multiplayer.get_peers().is_empty())
	var id: int = main.multiplayer.get_peers()[0]
	NetworkIdentityServer._push_queue[id] = {"qualquer": 1}
	main.leave()
	assert_dict(NetworkIdentityServer._push_queue).is_empty()
	main.host_enet(_free_port(), 3)
	await _until(func() -> bool: return main.session != null and main.session.is_open())
	assert_array(Array(main.multiplayer.get_peers())).is_empty()
	guest.leave()
	get_tree().set_multiplayer(null, branch.get_path())


func test_giving_up_before_the_room_opens_leaves_nothing_behind() -> void:
	var main: Main = _main()
	main.leave()
	var before: int = main.view.world.get_child_count()
	main.host_enet(_free_port())
	main.leave()
	# Na hora: um templo a mais correria junto com o de `play_alone`.
	assert_int(main.view.world.get_child_count()).is_equal(before)
	main.join_online("nada disso")
	main.leave()
	for _frame: int in 10:
		await get_tree().process_frame
	assert_object(main.session).is_null()
	assert_object(main.room).is_null()
	assert_int(main.view.world.get_child_count()).is_equal(before)


func test_a_room_that_fails_reports_it_and_the_next_one_opens() -> void:
	var main: Main = _main()
	var events: Array = []
	main.failed.connect(func(failure: EosRoom.Failure) -> void: events.append(failure))
	main.ended.connect(func(reason: Session.Reason) -> void: events.append(reason))
	main.join_online("nada disso")
	await _until(func() -> bool: return events.size() == 2)
	assert_int(events[0]).is_not_equal(EosRoom.Failure.NONE)
	assert_int(events[1]).is_equal(Session.Reason.CONNECT_FAILED)
	# Com sala da Epic, a janela espera a sala ser apagada antes de fechar.
	assert_bool(get_tree().auto_accept_quit).is_false()
	main.host_enet(_free_port())
	await _until(func() -> bool: return main.session != null and main.session.is_open())
	assert_int(main.closed).is_equal(-1)
	assert_object(main.room).is_null()
	assert_bool(get_tree().auto_accept_quit).is_true()


## Sem a resposta do anfitrião, o relógio fica esperando; sair precisa desistir
## dessa espera.
func test_leaving_while_the_clock_syncs_drops_the_wait() -> void:
	var main: Main = _main()
	var branch: Node = auto_free(Node.new())
	add_child(branch)
	get_tree().set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var host: Session = Session.new()
	branch.add_child(host)
	var port: int = _free_port()
	assert_int(host.host(port)).is_equal(OK)
	var waiting: Signal = NetworkTimeSynchronizer.on_initial_sync
	for turn: int in 2:
		main.join_enet("127.0.0.1", port)
		await _until(func() -> bool: return not waiting.get_connections().is_empty())
		assert_array(waiting.get_connections()).has_size(1)
		main.leave()
		assert_array(waiting.get_connections()).is_empty()
	host.leave()
	get_tree().set_multiplayer(null, branch.get_path())


## Quem ouve `ended` pode sair na hora, de dentro do sinal da própria `Session`.
func test_leaving_from_inside_the_end_signal_is_safe() -> void:
	var main: Main = _main()
	var branch: Node = auto_free(Node.new())
	add_child(branch)
	get_tree().set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var host: Session = Session.new()
	branch.add_child(host)
	var port: int = _free_port()
	assert_int(host.host(port)).is_equal(OK)
	host.locked = true
	var reasons: Array[Session.Reason] = []
	main.ended.connect(
		func(reason: Session.Reason) -> void:
			reasons.append(reason)
			main.leave()
	)
	main.join_enet("127.0.0.1", port)
	await _until(func() -> bool: return not reasons.is_empty())
	assert_array(reasons).contains_exactly([Session.Reason.REFUSED])
	assert_object(main.session).is_null()
	assert_int(main.closed).is_equal(-1)
	host.leave()
	get_tree().set_multiplayer(null, branch.get_path())


## Sem a interface, que voltaria ao menu e apagaria o motivo do fim da sala, e
## jogando sozinho, com templo e relógio de pé.
func _main() -> Main:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Main = scene_runner(path).scene() as Main
	main.ui.free()
	main.play_alone()
	return main


func _free_port() -> int:
	var probe: PacketPeerUDP = PacketPeerUDP.new()
	probe.bind(0)
	var port: int = probe.get_local_port()
	probe.close()
	return port


func _until(condition: Callable) -> void:
	var limit: int = Time.get_ticks_msec() + 10000
	while not condition.call() and Time.get_ticks_msec() < limit:
		await get_tree().process_frame
	assert_bool(condition.call()).is_true()


func _ids(main: Main) -> Array:
	return main.arena.players.map(func(player: Player) -> int: return player.id)
