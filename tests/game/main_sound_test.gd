extends GdUnitTestSuite

## A música e os sons acompanham o que a `Main` está mostrando.

var _real: String = Options.path


func before() -> void:
	Options.path = create_temp_dir("main_sound") + "/options.cfg"


func after() -> void:
	NetworkTime.stop()
	Options.path = _real


func test_the_music_follows_the_match_and_its_danger() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Main = scene_runner(path).scene() as Main
	main._process(0.0)
	assert_str(main.music.track).is_equal(&"menu")
	main.start_round([1], 1)
	main.sound.danger = Danger.Level.SLIPPING
	main._process(0.0)
	assert_str(main.music.track).is_equal(&"temple")
	assert_bool(main.music.danger).is_true()
	main._on_ended(Session.Reason.HOST_LEFT)
	main._process(0.0)
	assert_object(main.sound).is_null()
	assert_bool(main.music.danger).is_false()
	main.leave()
