extends GdUnitTestSuite

## A primeira abertura pede o aceite; as seguintes vão direto ao menu.

var _real: String = Options.path
var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	Options.path = create_temp_dir("license") + "/options.cfg"
	DirAccess.remove_absolute(Options.path)


func after_test() -> void:
	Options.path = _real
	Options.current.license = ""
	TranslationServer.set_locale(_locale)


func test_the_game_asks_once_and_remembers() -> void:
	var first: Main = _open()
	assert_str(first.ui.screen_id).is_equal(&"license")
	assert_bool(first.ui.back()).is_false()
	(first.ui.screen as LicenseScreen).accept_button.pressed.emit()
	assert_str(first.ui.screen_id).is_equal(&"menu")
	first.free()
	assert_str(_open().ui.screen_id).is_equal(&"menu")


func test_a_new_version_of_the_license_asks_again() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value(Options.SECTION, "license", "0")
	file.save(Options.path)
	assert_str(_open().ui.screen_id).is_equal(&"license")


func test_both_languages_carry_the_text_epic_requires() -> void:
	for language: String in LicenseScreen.TEXTS:
		var text: String = FileAccess.get_file_as_string(LicenseScreen.TEXTS[language])
		assert_str(text).contains("Epic Online Services")
		assert_int(text.count("\n\n")).is_equal(9)


func test_holding_down_scrolls_the_text() -> void:
	var main: Main = _open()
	await get_tree().process_frame
	await get_tree().process_frame
	var license: LicenseScreen = main.ui.screen
	Input.action_press(&"ui_down")
	license._process(0.5)
	assert_int(license.scroll.scroll_vertical).is_greater(100)
	# Passar do fim não atrasa a volta.
	license._process(60.0)
	var last: int = license.scroll.scroll_vertical
	Input.action_release(&"ui_down")
	Input.action_press(&"ui_up")
	license._process(0.1)
	Input.action_release(&"ui_up")
	assert_int(license.scroll.scroll_vertical).is_less(last)


func test_the_text_follows_the_language() -> void:
	for language: String in ["pt_BR", "en"]:
		Options.current.language = language
		TranslationServer.set_locale(language)
		var screen: LicenseScreen = auto_free(LicenseScreen.new())
		add_child(screen)
		screen.build()
		var text: Label = screen.scroll.get_child(-1)
		var path: String = LicenseScreen.TEXTS[language.left(2)]
		assert_str(text.text).is_equal(FileAccess.get_file_as_string(path))


func _open() -> Main:
	var main: Main = auto_free((load("res://game/main.tscn") as PackedScene).instantiate())
	add_child(main)
	return main
