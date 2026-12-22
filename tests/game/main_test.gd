extends GdUnitTestSuite

## O projeto abre: a cena principal existe e entra na árvore sem erro.


func test_main_scene_opens() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var runner: GdUnitSceneRunner = scene_runner(path)
	await runner.simulate_frames(2)
	assert_object(runner.scene()).is_not_null()
