extends GdUnitTestSuite

## As faixas repetem, e a camada de perigo dura o mesmo que a música: senão sai do compasso.

const DIR: String = "res://assets/audio/music/"


func _track(track: String) -> AudioStreamOggVorbis:
	return load(DIR + track + ".ogg") as AudioStreamOggVorbis


func test_every_track_loops() -> void:
	for track: String in ["temple", "temple_danger", "menu"]:
		assert_bool(_track(track).loop).override_failure_message(track).is_true()


func test_the_danger_layer_stays_in_step() -> void:
	var gap: float = _track("temple").get_length() - _track("temple_danger").get_length()
	assert_float(gap).is_equal_approx(0.0, 0.001)


func test_the_danger_layer_comes_and_goes_without_restarting_the_track() -> void:
	var music: Music = auto_free(Music.new())
	add_child(music)
	music.set_process(false)
	music.play(&"menu")
	music._process(2.0)
	music.play(&"temple")
	music.danger = true
	music._process(0.5)
	assert_float(music.danger_volume()).is_equal(0.5)
	assert_bool(music._tracks[&"menu"].playing).is_true()
	music._process(2.0)
	assert_float(music.danger_volume()).is_equal(1.0)
	assert_bool(music._tracks[&"menu"].playing).is_false()
	assert_bool(music._tracks[&"temple"].playing).is_true()
	music.danger = false
	music._process(2.0)
	assert_float(music.danger_volume()).is_equal(0.0)
	assert_float(music._layers.get_sync_stream_volume(1)).is_equal(Music.SILENT_DB)


func test_going_back_to_a_fading_track_does_not_restart_it() -> void:
	var music: Music = auto_free(Music.new())
	add_child(music)
	music.set_process(false)
	music.play(&"menu")
	music._process(2.0)
	music._tracks[&"menu"].seek(3.0)
	music.play(&"temple")
	music._process(0.5)
	music.play(&"menu")
	assert_float(music._tracks[&"menu"].get_playback_position()).is_greater_equal(2.9)
