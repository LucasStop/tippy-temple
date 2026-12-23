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
	main.sound.set_process(false)
	main.sound.danger = Danger.Level.TIPPING
	main._process(0.0)
	assert_bool(main.view.shaking).is_true()
	main.view._shake(1.5 / PixelView.SHAKES_PER_SECOND)
	assert_float(main.view._camera.h_offset).is_not_equal(0.0)
	Options.current.reduce_motion = true
	main.view._shake(0.1)
	assert_float(main.view._camera.h_offset).is_equal(0.0)
	Options.current.reduce_motion = false
	main.sound.danger = Danger.Level.SLIPPING
	main._process(0.0)
	assert_str(main.music.track).is_equal(&"temple")
	assert_bool(main.music.danger).is_true()
	assert_bool(main.view.shaking).is_false()
	main._on_ended(Session.Reason.HOST_LEFT)
	main._process(0.0)
	assert_object(main.sound).is_null()
	assert_bool(main.music.danger).is_false()
	main.leave()
