extends Node

## Um dos dois jogadores do `flow_ui.sh`: joga o fluxo de T01 e T02 pela
## interface de verdade, só com teclado, sobre ENet. Grava um PNG por passo e sai
## com 1 no primeiro passo que não acontecer.

const SIZE: Vector2i = Vector2i(960, 540)
const STEP_SECONDS: float = 25.0
## Tempo para a entrada do painel terminar antes da captura.
const SETTLE_SECONDS: float = 0.5

var _main: Main
var _ui: Interface
var _role: String = ""
var _out: String = ""
var _step: int = 0


func _ready() -> void:
	var args: Dictionary[String, String] = {}
	for argument: String in OS.get_cmdline_user_args():
		args[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	_role = args["--flow"]
	_out = args["--out"]
	# Nunca ler nem gravar as opções e o progresso de quem joga.
	Options.path = "user://flow_%s.cfg" % _role
	ProgressFile.path = ""
	var file: ConfigFile = ConfigFile.new()
	file.set_value("options", "language", "pt_BR" if _role == "host" else "en")
	file.save(Options.path)
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	_ui = _main.ui
	var window: Window = get_window()
	window.size = SIZE
	var corner: Vector2i = DisplayServer.screen_get_position() + Vector2i(40, 80)
	window.position = corner + Vector2i(0 if _role == "host" else SIZE.x + 20, 0)
	if _role == "host":
		await _host()
	else:
		await _guest()
	print("FLUXO %s ok" % _role)
	get_tree().quit(0)


func _host() -> void:
	await _until("menu", func() -> bool: return _ui.screen_id == &"menu")
	await _shot("menu")
	await _key(KEY_ENTER)
	await _until("formulário de criar", func() -> bool: return _ui.screen_id == &"create")
	await _shot("criar")
	await _key(KEY_ENTER)
	await _until("lobby", func() -> bool: return _ui.screen_id == &"lobby")
	print("FLUXO sala aberta")
	var lobby: LobbyScreen = _ui.screen
	await _walk_to(lobby.nickname, KEY_DOWN)
	await _type("Lia")
	await _key(KEY_ENTER)
	await _until("o convidado pronto, com apelido", _both_ready)
	await _until("começar liberado", func() -> bool: return not lobby.start_button.disabled)
	await _shot("lobby")
	await _walk_to(lobby.start_button, KEY_DOWN)
	await _key(KEY_ENTER)
	await _until("a partida sem lobby", _in_match)
	await _shot("partida")
	# O convidado captura a partida antes de o anfitrião sair.
	await get_tree().create_timer(4.0).timeout
	_main.open_menu()
	await get_tree().create_timer(2.0).timeout


func _guest() -> void:
	await _until("menu", func() -> bool: return _ui.screen_id == &"menu")
	await _shot("menu")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _until("formulário de entrar", func() -> bool: return _ui.screen_id == &"join")
	await _type("xxxxx")
	await _key(KEY_ENTER)
	var join: JoinScreen = _ui.screen
	await _until("o erro no formulário", func() -> bool: return join.error_key == "ERR_WRONG")
	await _until("a sala desfeita", func() -> bool: return _main.closed == -1)
	await _shot("codigo-errado")
	for letter: int in 5:
		await _key(KEY_BACKSPACE)
	await _type("local")
	await _key(KEY_ENTER)
	await _until("lobby", func() -> bool: return _ui.screen_id == &"lobby")
	await _type("Bruno")
	await _key(KEY_ENTER)
	await _until("o anfitrião, com apelido", _both_ready)
	await _shot("lobby")
	await _until("a partida sem lobby", _in_match)
	await _shot("partida")
	await _until(
		"o diálogo de queda",
		func() -> bool: return _ui.dialog != null and _ui.dialog.title.key == "DLG_HOST_LEFT"
	)
	await _shot("anfitriao-saiu")
	await _key(KEY_ENTER)
	await _until("o menu", func() -> bool: return _ui.dialog == null and _ui.screen_id == &"menu")


func _both_ready() -> bool:
	var names: Array = (
		_main
		. lobby
		. members
		. filter(func(member: GameLobby.Member) -> bool: return member.ready)
		. map(func(member: GameLobby.Member) -> String: return member.nickname)
	)
	return names == ["Lia", "Bruno"]


func _in_match() -> bool:
	return _ui.screen == null and _main.arena != null and _main.arena.players.size() == 2


func _until(what: String, condition: Callable) -> void:
	var limit: int = Time.get_ticks_msec() + int(STEP_SECONDS * 1000)
	while not condition.call():
		if Time.get_ticks_msec() > limit:
			await _fail(what)
		await get_tree().process_frame


func _walk_to(target: Control, direction: Key) -> void:
	for step: int in 8:
		if get_viewport().gui_get_focus_owner() == target:
			return
		await _key(direction)
	await _fail("foco em %s pelo teclado" % target)


func _fail(what: String) -> void:
	print("FLUXO %s FALHOU esperando: %s" % [_role, what])
	await _shot("falha")
	get_tree().quit(1)
	# Parado até o processo sair.
	await get_tree().create_timer(STEP_SECONDS).timeout


func _type(text: String) -> void:
	for index: int in text.length():
		var letter: String = text[index]
		await _key(OS.find_keycode_from_string(letter.to_upper()), text.unicode_at(index))


func _key(code: Key, unicode: int = 0) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = unicode
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
	await get_tree().process_frame


func _shot(name_of_step: String) -> void:
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	await RenderingServer.frame_post_draw
	_step += 1
	var path: String = "%s/%s-%d-%s.png" % [_out, _role, _step, name_of_step]
	get_window().get_texture().get_image().save_png(path)
	print("FLUXO %s %s" % [_role, path])
