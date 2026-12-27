extends GdUnitTestSuite

const CSV: String = "res://ui/texts.csv"
## Toda chave começa por um destes, o que permite achá-las no código.
const PREFIXES: String = "MENU|COMMON|ROOM|HUD|END|OPT|INPUT|DLG|ERR|CHAR|ACTION|REASON|LICENSE"


func test_every_key_has_both_languages() -> void:
	var rows: Dictionary[String, PackedStringArray] = _rows()
	assert_int(rows.size()).is_greater(100)
	for key: String in rows:
		var row: PackedStringArray = rows[key]
		assert_int(row.size()).override_failure_message(key).is_equal(3)
		assert_str(row[1]).override_failure_message(key + " sem pt_BR").is_not_empty()
		assert_str(row[2]).override_failure_message(key + " sem en").is_not_empty()


func test_every_key_used_in_ui_exists() -> void:
	var rows: Dictionary[String, PackedStringArray] = _rows()
	var pattern: RegEx = RegEx.create_from_string('"((?:%s)_[A-Z0-9_]+)"' % PREFIXES)
	var used: int = 0
	for path: String in _scripts("res://ui"):
		for found: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
			used += 1
			var key: String = found.get_string(1)
			assert_bool(rows.has(key)).override_failure_message(path + ": " + key).is_true()
	assert_int(used).is_greater(20)


## O silêncio da rede chega igual à saída de quem hospeda: a tela não pode acusar ninguém.
func test_the_host_left_notice_admits_a_dropped_connection() -> void:
	var rows: Dictionary[String, PackedStringArray] = _rows()
	for key: String in ["DLG_HOST_LEFT", "REASON_HOST_LEFT"]:
		assert_str(rows[key][1]).contains("conexão caiu")
		assert_str(rows[key][2]).contains("connection dropped")


## Pega a tradução não registrada ou o `.translation` velho.
func test_translations_are_registered_and_current() -> void:
	var before: String = TranslationServer.get_locale()
	var rows: Dictionary[String, PackedStringArray] = _rows()
	for column: int in [1, 2]:
		TranslationServer.set_locale("pt_BR" if column == 1 else "en")
		for key: String in rows:
			assert_str(tr(key)).is_equal(rows[key][column])
	TranslationServer.set_locale(before)


func test_every_enum_value_of_main_has_a_text() -> void:
	var rows: Dictionary[String, PackedStringArray] = _rows()
	var keys: Array = []
	for result: int in MatchRules.Result.values():
		if result != MatchRules.Result.NONE:
			keys.append(GameTexts.RESULTS[result])
	for reason: int in Session.Reason.values():
		keys.append(GameTexts.REASONS[reason])
	for failure: int in EosRoom.Failure.values():
		if failure != EosRoom.Failure.NONE:
			keys.append(GameTexts.FAILURES[failure])
	for key: String in keys:
		assert_bool(rows.has(key)).override_failure_message(key).is_true()


func _rows() -> Dictionary[String, PackedStringArray]:
	var file: FileAccess = FileAccess.open(CSV, FileAccess.READ)
	file.get_csv_line()
	var rows: Dictionary[String, PackedStringArray] = {}
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() > 1:
			assert_bool(rows.has(row[0])).override_failure_message("repetida " + row[0]).is_false()
			rows[row[0]] = row
	return rows


func _scripts(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(sub)))
	return found
