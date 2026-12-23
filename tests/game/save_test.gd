extends GdUnitTestSuite

## US-12: arquivo de progresso e quando o ouro é gravado.

const OLD: String = "res://tests/fixtures/progress_v0.json"

var _folder: String
var _path: String


func before_test() -> void:
	_folder = create_temp_dir("progress")
	_path = _folder + "/progress.json"
	# A pasta temporária é a mesma para a suíte inteira.
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(_path + suffix)
	ProgressFile.path = _path


func after_test() -> void:
	ProgressFile.path = ""


func test_without_a_path_nothing_is_read() -> void:
	ProgressFile.path = ""
	_write(".bak", '{"version": 1, "gold": 50}')
	assert_int(ProgressFile.gold()).is_equal(0)
	DirAccess.remove_absolute(".bak")


func test_no_test_or_tool_touches_the_real_file() -> void:
	# Cópia sem nome: a original já teve o caminho trocado por outro teste.
	var script: GDScript = GDScript.new()
	var source: String = FileAccess.get_file_as_string("res://game/save/progress_file.gd")
	script.source_code = source.replace("class_name ProgressFile\n", "")
	script.reload()
	assert_str(script.get("path")).is_empty()
	# As ferramentas com janela desligam o arquivo por conta própria.
	var tools: Array[String] = ["res://tests/e2e/driver.gd"]
	for file: String in DirAccess.get_files_at("res://tests/visual/"):
		if file.get_extension() == "gd":
			tools.append("res://tests/visual/" + file)
	assert_int(tools.size()).is_greater(1)
	for tool: String in tools:
		assert_str(FileAccess.get_file_as_string(tool)).override_failure_message(tool).contains(
			'\n\tProgressFile.path = ""\n'
		)


func test_gold_adds_up_and_the_file_has_only_version_and_gold() -> void:
	assert_int(ProgressFile.gold()).is_equal(0)
	assert_bool(ProgressFile.add(100)).is_true()
	assert_bool(ProgressFile.add(250)).is_true()
	assert_int(ProgressFile.gold()).is_equal(350)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_path))
	assert_array(data.keys()).contains_exactly_in_any_order(["version", "gold"])
	assert_int(int(data["version"])).is_equal(ProgressFile.VERSION)
	assert_str(FileAccess.get_file_as_string(_path + ".bak")).contains("100")
	assert_bool(FileAccess.file_exists(_path + ".tmp")).is_false()


func test_a_broken_or_missing_file_falls_back_to_the_backup() -> void:
	ProgressFile.add(100)
	ProgressFile.add(250)
	_write(_path, '{"version": 1, "go')
	assert_int(ProgressFile.gold()).is_equal(100)
	# Gravar por cima do estragado não pode levar o estrago para a cópia.
	assert_bool(ProgressFile.add(10)).is_true()
	assert_int(ProgressFile.gold()).is_equal(110)
	assert_str(FileAccess.get_file_as_string(_path + ".bak")).contains("100")
	DirAccess.remove_absolute(_path)
	assert_int(ProgressFile.gold()).is_equal(100)


func test_an_interrupted_write_keeps_the_previous_gold() -> void:
	ProgressFile.add(100)
	_write(_path + ".tmp", '{"vers')
	assert_int(ProgressFile.gold()).is_equal(100)


## Disco cheio: o temporário aceita a escrita, mas não abre de volta.
func test_a_temporary_that_does_not_read_back_is_not_swapped_in() -> void:
	ProgressFile.add(100)
	_write(_path + ".tmp", "")
	var write_only: FileAccess.UnixPermissionFlags = FileAccess.UNIX_WRITE_OWNER
	FileAccess.set_unix_permissions(_path + ".tmp", write_only)
	assert_bool(ProgressFile.add(50)).is_false()
	assert_int(ProgressFile.gold()).is_equal(100)


func test_bad_content_starts_from_zero() -> void:
	var bad: Array[String] = [
		"",
		"lixo",
		"[1]",
		"null",
		'{"version": 1}',
		'{"version": 1, "gold": "100"}',
		'{"version": 1, "gold": -5}',
		'{"version": 1, "gold": 1.5}',
		'{"version": 1, "gold": 1e300}',
		'{"version": 1, "gold": 1e999}',
		'{"version": "1", "gold": 100}',
		'{"version": -1, "gold": 100}',
	]
	for text: String in bad:
		_write(_path, text)
		assert_int(ProgressFile.gold()).override_failure_message(text.left(60)).is_equal(0)
	assert_bool(ProgressFile.add(100)).is_true()
	assert_int(ProgressFile.gold()).is_equal(100)


func test_the_total_stops_at_the_limit() -> void:
	ProgressFile.add(ProgressFile.MAX_GOLD)
	ProgressFile.add(ProgressFile.MAX_GOLD)
	assert_int(ProgressFile.gold()).is_equal(ProgressFile.MAX_GOLD)


func test_an_old_file_is_converted() -> void:
	DirAccess.copy_absolute(OLD, _path)
	assert_int(ProgressFile.gold()).is_equal(350)
	ProgressFile.add(100)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_path))
	assert_int(int(data["version"])).is_equal(1)
	assert_int(int(data["gold"])).is_equal(450)


func test_a_newer_file_is_never_overwritten() -> void:
	var huge: String = '{"version": 2, "gold": 900}'.rpad(ProgressFile.MAX_BYTES + 1)
	var texts: Array[String] = ['{"version": 2, "gold": 900}', '{"version": 2}', huge]
	texts.append('{"version": 1e300, "gold": 900}')
	for text: String in texts:
		for newer: String in [_path, _path + ".bak"]:
			DirAccess.remove_absolute(_path)
			DirAccess.remove_absolute(_path + ".bak")
			_write(newer, text)
			assert_bool(ProgressFile.add(100)).is_false()
			assert_str(FileAccess.get_file_as_string(newer)).is_equal(text)
	# O ouro da cópia é mais velho que o arquivo que este jogo não entende.
	_write(_path, huge)
	_write(_path + ".bak", '{"version": 1, "gold": 50}')
	assert_int(ProgressFile.gold()).is_equal(0)


func test_a_finished_round_is_saved_once() -> void:
	var main: Main = _main([1])
	main.round_ended.emit(MatchRules.Result.VICTORY, 350)
	main.round_ended.emit(MatchRules.Result.VICTORY, 350)
	# O anfitrião sai depois do resultado: nada a mais.
	main.leave()
	assert_int(ProgressFile.gold()).is_equal(350)


func test_every_round_adds_to_the_last_one() -> void:
	var main: Main = _main([1])
	main.round_ended.emit(MatchRules.Result.VICTORY, 350)
	main.start_round([1], 2)
	main.round_ended.emit(MatchRules.Result.DEFEAT, 100)
	assert_int(ProgressFile.gold()).is_equal(450)


func test_an_escape_without_gold_writes_nothing() -> void:
	_main([1]).round_ended.emit(MatchRules.Result.ESCAPE, 0)
	assert_bool(FileAccess.file_exists(_path)).is_false()


func test_a_victory_not_yet_announced_is_paid_in_full() -> void:
	var main: Main = _main([1])
	_end(main, MatchRules.Result.VICTORY, 350)
	main.leave()
	assert_int(ProgressFile.gold()).is_equal(350)


func test_the_host_leaving_counts_as_defeat() -> void:
	var main: Main = _main([1])
	_end(main, MatchRules.Result.NONE, 300)
	_keeper(main)._host = false
	main.ended.emit(Session.Reason.HOST_LEFT)
	assert_int(ProgressFile.gold()).is_equal(150)


func test_a_host_that_quits_the_game_counts_as_defeat() -> void:
	var main: Main = _main([1])
	_end(main, MatchRules.Result.NONE, 300)
	_keeper(main).free()
	assert_int(ProgressFile.gold()).is_equal(150)


func test_a_host_that_leaves_the_room_counts_as_defeat() -> void:
	var main: Main = _main([1])
	_end(main, MatchRules.Result.NONE, 300)
	main.leave()
	assert_int(ProgressFile.gold()).is_equal(150)


func test_a_guest_that_quits_or_never_played_earns_nothing() -> void:
	var main: Main = _main([1])
	_end(main, MatchRules.Result.NONE, 300)
	_keeper(main)._host = false
	main.leave()
	main.start_round([7, 8], 2)
	main.round_ended.emit(MatchRules.Result.VICTORY, 300)
	assert_int(ProgressFile.gold()).is_equal(0)


func _main(ids: Array[int]) -> Main:
	var main: Main = auto_free(preload("res://game/main.tscn").instantiate())
	add_child(main)
	main.start_round(ids, 1)
	return main


func _keeper(main: Main) -> ProgressKeeper:
	for child: Node in main.get_children():
		if child is ProgressKeeper:
			return child
	return null


func _end(main: Main, result: MatchRules.Result, gold: int) -> void:
	main.arena.result = result
	main.arena.gold = gold


func _write(to: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	file.store_string(text)
	file.close()
