class_name Options
extends RefCounted

## Opções do jogador em `user://options.cfg` (US-10). Carregar nunca grava; o que
## estiver inválido no arquivo fica no padrão. Quem muda uma opção chama `apply`
## e `save`. Teclas e botões trocados vivem no `InputMap` (ver `Controls`).

## Depois de `apply`, para a interface se redesenhar.
signal changed

const AUTO: String = "auto"
const LANGUAGES: Array[String] = [AUTO, "pt_BR", "en"]
const TEXT_SCALE_MAX: float = 1.5
const NICKNAME_LENGTH: int = 16
const SECTION: String = "options"
## Seções do arquivo com as entradas trocadas, e se são botões de controle.
const DEVICES: Dictionary[String, bool] = {"keyboard": false, "gamepad": true}
const BUSES: Dictionary[StringName, StringName] = {
	&"Master": &"volume_master", &"Music": &"volume_music", &"Sfx": &"volume_sfx"
}
const NAMES: Array[StringName] = [
	&"volume_master",
	&"volume_music",
	&"volume_sfx",
	&"language",
	&"text_scale",
	&"reduce_motion",
	&"fullscreen",
	&"toggle_crouch",
	&"toggle_push",
	&"captions",
	&"nickname",
	&"license",
]

static var current: Options = Options.new()
## Os testes trocam para não ler nem escrever o arquivo de quem joga.
static var path: String = "user://options.cfg"

var volume_master: float = 1.0:
	set(value):
		volume_master = clampf(value, 0.0, 1.0)
var volume_music: float = 1.0:
	set(value):
		volume_music = clampf(value, 0.0, 1.0)
var volume_sfx: float = 1.0:
	set(value):
		volume_sfx = clampf(value, 0.0, 1.0)
var language: String = AUTO:
	set(value):
		language = value if value in LANGUAGES else AUTO
var text_scale: float = 1.0:
	set(value):
		text_scale = clampf(value, 1.0, TEXT_SCALE_MAX)
var reduce_motion: bool = false
var fullscreen: bool = false
var toggle_crouch: bool = false
var toggle_push: bool = false
var captions: bool = false
## Versão da licença que o jogador aceitou (`LicenseScreen`).
var license: String = ""
var nickname: String = "":
	set(value):
		nickname = clean_nickname(value)


## Sem caracteres de controle e com até 16 caracteres.
static func clean_nickname(text: String) -> String:
	var clean: String = ""
	for index: int in text.length():
		var code: int = text.unicode_at(index)
		if code >= 32 and (code < 127 or code > 159):
			clean += text[index]
	return clean.strip_edges().left(NICKNAME_LENGTH).strip_edges()


static func locale_for(choice: String, system: String) -> String:
	if choice != AUTO:
		return choice
	return "pt_BR" if system.begins_with("pt") else "en"


func load_file() -> void:
	var defaults: Options = Options.new()
	for option: StringName in NAMES:
		set(option, defaults.get(option))
	Controls.register()
	for action: StringName in Controls.KEYS:
		Controls.reset(action)
	var file: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists(path) and file.load(path) == OK:
		for option: StringName in NAMES:
			var value: Variant = file.get_value(SECTION, option, get(option))
			if _is_valid(option, value):
				set(option, value)
		_load_bindings(file)
	apply()


func apply() -> void:
	for bus: StringName in BUSES:
		var volume: float = get(BUSES[bus])
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), volume)
	TranslationServer.set_locale(locale_for(language, OS.get_locale()))
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var full: bool = (
		mode
		in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	)
	# Só quando difere, para não desfazer uma janela maximizada.
	if fullscreen != full:
		DisplayServer.window_set_mode(
			(
				DisplayServer.WINDOW_MODE_FULLSCREEN
				if fullscreen
				else DisplayServer.WINDOW_MODE_WINDOWED
			)
		)
	changed.emit()


## Escreve ao lado e troca, para um fechamento no meio não estragar o arquivo.
func save() -> Error:
	var file: ConfigFile = ConfigFile.new()
	for option: StringName in NAMES:
		file.set_value(SECTION, option, get(option))
	for section: String in DEVICES:
		var pad: bool = DEVICES[section]
		for action: StringName in Controls.KEYS:
			var codes: PackedStringArray = Controls.codes_of(action, pad)
			if codes != Controls.default_codes(action, pad):
				file.set_value(section, action, codes)
	var temporary: String = path + ".tmp"
	var error: Error = file.save(temporary)
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary, path)


func _is_valid(option: StringName, value: Variant) -> bool:
	var kind: int = typeof(get(option))
	if kind == TYPE_BOOL:
		return value is bool
	if kind == TYPE_FLOAT:
		if not (value is float or value is int):
			return false
		# NaN falha nas duas comparações.
		var low: float = 1.0 if option == &"text_scale" else 0.0
		var high: float = TEXT_SCALE_MAX if option == &"text_scale" else 1.0
		return value >= low and value <= high
	if not value is String:
		return false
	return value in LANGUAGES if option == &"language" else value == clean_nickname(value)


func _load_bindings(file: ConfigFile) -> void:
	var changes: Array[Array] = []
	for section: String in DEVICES:
		var pad: bool = DEVICES[section]
		for action: StringName in Controls.KEYS:
			if not file.has_section_key(section, action):
				continue
			var value: Variant = file.get_value(section, action)
			if _are_codes(value, pad):
				Controls.assign(action, pad, PackedStringArray(value))
				changes.append([action, pad])
	# Só depois de tudo aplicado, senão uma troca entre duas ações pareceria conflito.
	var again: bool = true
	while again:
		again = false
		for change: Array in changes.duplicate():
			if _clashes(change[0], change[1]):
				Controls.assign(change[0], change[1], Controls.default_codes(change[0], change[1]))
				changes.erase(change)
				again = true


func _are_codes(value: Variant, pad: bool) -> bool:
	if not (value is PackedStringArray or value is Array) or value.is_empty():
		return false
	for code: Variant in value:
		if not code is String or Controls.event_of(code) == null:
			return false
		if (code as String).begins_with("button:") != pad:
			return false
	return true


func _clashes(action: StringName, pad: bool) -> bool:
	for code: String in Controls.codes_of(action, pad):
		if Controls.conflict(action, Controls.event_of(code)) != &"":
			return true
	return false
