extends GdUnitTestSuite

## O projeto abre: a cena principal existe e entra na árvore sem erro.


func test_main_scene_opens() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var runner: GdUnitSceneRunner = scene_runner(path)
	await runner.simulate_frames(2)
	assert_object(runner.scene()).is_not_null()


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
	main._open_room({"--online": "nada disso"})
	await runner.simulate_frames(10)
	assert_int(main.closed).is_equal(Session.Reason.CONNECT_FAILED)
	assert_str(main._title).contains("WRONG_CODE")


## A travada do primeiro desenho tem de acontecer antes de haver sala.
func test_the_temple_is_drawn_before_the_room_opens() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var runner: GdUnitSceneRunner = scene_runner(path)
	var main: Main = runner.scene() as Main
	var before: int = main.view.world.get_child_count()
	main._open_room({"--join": ""})
	assert_object(main.session).is_null()
	assert_int(main.view.world.get_child_count()).is_equal(before + 1)
	await runner.simulate_frames(10)
	assert_object(main.session).is_not_null()
	assert_int(main.view.world.get_child_count()).is_equal(before)


func _ids(main: Main) -> Array:
	return main.arena.players.map(func(player: Player) -> int: return player.id)
