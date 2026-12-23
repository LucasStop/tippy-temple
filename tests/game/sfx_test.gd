extends GdUnitTestSuite

## Os efeitos sonoros abrem, e só os arquivos *_loop repetem.

const NAMES: Array[String] = [
	"creak_loop",
	"step_1",
	"step_2",
	"step_3",
	"step_4",
	"step_heavy_1",
	"step_heavy_2",
	"step_heavy_3",
	"pick",
	"drop",
	"drag_loop",
	"slide_loop",
	"fall",
	"crack",
	"flip",
	"deliver",
	"ui_move",
	"ui_confirm",
	"ui_back",
	"ui_error",
	"ui_ready",
	"danger",
]


func test_every_effect_loads_and_only_loops_repeat() -> void:
	for sound: String in NAMES:
		var stream: AudioStreamWAV = load("res://assets/audio/sfx/%s.wav" % sound) as AudioStreamWAV
		assert_object(stream).override_failure_message(sound).is_not_null()
		if stream == null:
			continue
		assert_bool(stream.stereo).override_failure_message(sound).is_false()
		assert_int(stream.mix_rate).override_failure_message(sound).is_equal(48000)
		assert_float(stream.get_length()).override_failure_message(sound).is_greater(0.0)
		if not sound.ends_with("_loop"):
			assert_int(stream.loop_mode).override_failure_message(sound).is_equal(
				AudioStreamWAV.LOOP_DISABLED
			)
			continue
		assert_int(stream.loop_mode).override_failure_message(sound).is_equal(
			AudioStreamWAV.LOOP_FORWARD
		)
		# comprimido, o arquivo perde a emenda
		assert_int(stream.format).override_failure_message(sound).is_equal(
			AudioStreamWAV.FORMAT_16_BITS
		)
		# a volta é no quadro zero e no último: qualquer outro ponto desfaz a emenda medida
		assert_int(stream.loop_begin).override_failure_message(sound).is_zero()
		var frames: int = roundi(stream.get_length() * stream.mix_rate)
		# o importador conta até o último quadro (frames - 1)
		assert_int(stream.loop_end).override_failure_message(sound).is_between(frames - 1, frames)


## Um arquivo fora da lista entraria no jogo sem passar pelo teste acima.
func test_the_list_has_every_file() -> void:
	var files: Array[String] = []
	for file: String in DirAccess.get_files_at("res://assets/audio/sfx"):
		if file.ends_with(".wav"):
			files.append(file.get_basename())
	assert_array(files).contains_exactly_in_any_order(NAMES)
