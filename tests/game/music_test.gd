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
