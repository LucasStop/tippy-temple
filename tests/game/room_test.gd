extends GdUnitTestSuite

## O que o menu chama em `Main`: fundo, abrir sala, começar e código errado.

var _real: String = Options.path


func before() -> void:
	Options.path = create_temp_dir("room") + "/options.cfg"


func after() -> void:
	Options.path = _real


func after_test() -> void:
	NetworkTime.stop()


func _until(condition: Callable) -> void:
	var limit: int = Time.get_ticks_msec() + 10000
	while not condition.call() and Time.get_ticks_msec() < limit:
		await get_tree().process_frame
	assert_bool(condition.call()).is_true()


func _open_main() -> Main:
	return scene_runner(ProjectSettings.get_setting("application/run/main_scene")).scene() as Main


func test_the_menu_shows_a_temple_without_players() -> void:
	var main: Main = _open_main()
	main.open_menu()
	assert_object(main.arena).is_null()
	assert_object(main._backdrop).is_not_null()
	main.play_alone()
	assert_object(main._backdrop).is_null()
	assert_object(main.arena).is_not_null()


func test_a_menu_room_waits_for_the_host_and_for_two() -> void:
	var main: Main = _open_main()
	main._enet_address = "127.0.0.1"
	main._port = 24750 + OS.get_process_id() % 40
	main.open_menu()
	assert_str(main.room_code()).is_empty()
	main.create_room(2)
	await _until(func() -> bool: return main.lobby.me() != null)
	assert_str(main.room_code()).is_equal(Main.ENET_CODE)
	assert_bool(main._auto_start).is_false()
	assert_bool(main.can_start()).is_false()
	main.start_match()
	assert_object(main.arena).is_null()
	assert_object(main._backdrop).is_not_null()
	main.set_nickname(" Ana ")
	assert_str(main.lobby.me().nickname).is_equal("Ana")
	# A sala cai sozinha: ninguém pode sobrar na lista.
	main.session.leave()
	assert_int(main.closed).is_equal(Session.Reason.LEFT)
	assert_object(main.lobby.me()).is_null()
	main.open_menu()
	Options.current.nickname = ""


func test_a_wrong_code_fails_before_connecting() -> void:
	var main: Main = _open_main()
	main._enet_address = "127.0.0.1"
	var failures: Array = []
	main.failed.connect(func(failure: EosRoom.Failure) -> void: failures.append(failure))
	main.join_room("AB23C")
	assert_array(failures).is_equal([EosRoom.Failure.WRONG_CODE])
	assert_int(main.closed).is_equal(Session.Reason.CONNECT_FAILED)
