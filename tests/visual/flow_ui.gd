extends Node

## Um dos dois jogadores do `flow_ui.sh`: vai do menu a uma segunda sala pela
## interface de verdade, só com teclado, sobre ENet. A partida quem joga é o robô
## do E2E. Grava um PNG por passo e sai
## com 1 no primeiro passo que não acontecer.

const Bot: GDScript = preload("res://tests/e2e/bot.gd")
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


func _accept_license() -> void:
	await _until("a licença", func() -> bool: return _ui.screen_id == &"license")
	await _shot("licenca")
	await _key(KEY_ENTER)


func _host() -> void:
	await _accept_license()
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
	await _until("a partida com o HUD", _in_match)
	await _until("o lugar apontado", func() -> bool: return not _main.pings.spots.is_empty())
	await _shot("apontado")
	await _play_to_victory()
	await _key(KEY_ESCAPE)
	await _until("a pausa", func() -> bool: return _ui.dialog != null)
	await _shot("pausa")
	# Sair da partida é a última das três ações.
	await _key(KEY_RIGHT)
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	await _until("a pergunta", func() -> bool: return _title() == "HUD_LEAVE_ASK")
	await _shot("sair")
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	await _until("o menu", func() -> bool: return _ui.screen_id == &"menu")
	# A porta da sala anterior só fica livre no quadro seguinte.
	await get_tree().create_timer(1.0).timeout
	await _key(KEY_ENTER)
	await _until("criar de novo", func() -> bool: return _ui.screen_id == &"create")
	await _key(KEY_ENTER)
	await _until("a sala nova", func() -> bool: return _ui.screen_id == &"lobby")
	await _shot("nova-sala")


func _guest() -> void:
	await _accept_license()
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
	await _until("a partida com o HUD", _in_match)
	await get_tree().create_timer(1.0).timeout
	await _key(KEY_F)
	await _shot("apontado")
	await _play_to_victory()
	await _until("o diálogo de queda", func() -> bool: return _title() == "DLG_HOST_LEFT")
	await _shot("anfitriao-saiu")
	await _key(KEY_ENTER)
	await _until("o menu", func() -> bool: return _ui.dialog == null and _ui.screen_id == &"menu")


## Uma partida inteira, a tela de fim e o começo da seguinte.
func _play_to_victory() -> void:
	var first: Arena = _main.arena
	var bot: Node = Bot.new()
	bot.arena = first
	bot.me = multiplayer.get_unique_id()
	bot.fetch = _role == "guest"
	first.add_child(bot)
	await _until("o fim da partida", func() -> bool: return _ui.screen_id == &"result")
	bot.queue_free()
	for action: StringName in [&"left", &"right", &"up", &"down", &"act"]:
		Input.action_release(action)
	if (_ui.screen as ResultScreen).title.key != "END_VICTORY":
		await _fail("vitória")
	await _shot("fim")
	await _until("a partida seguinte", func() -> bool: return _in_match() and _main._round == 2)


func _title() -> String:
	return _ui.dialog.title.key if _ui.dialog != null else ""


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
	return _ui.screen_id == &"hud" and _main.arena != null and _main.arena.players.size() == 2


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
