extends Node

## Grava o PNG de um estado da interface numa janela real, sobre o templo de
## verdade. Rodar por `tests/visual/capture_ui.sh`, que segura a vaga da janela.
## Cada tela nova registra os seus estados em `_states`.

const FAKE_MAIN: GDScript = preload("res://tests/ui/fake_main.gd")
const SAVED_GOLD: int = 1250
## Quadros até o templo aquecer os shaders e a entrada do painel terminar.
const SETTLE_SECONDS: float = 1.0
const NAMES: Array[String] = ["Lia", "Bruno", "Cacá", "Maximiliano Neto"]

var _fake: FAKE_MAIN = FAKE_MAIN.new()
var _game: Main
var _ui: Interface
var _gold: int = SAVED_GOLD


## Nome do estado e o que fazer com o menu já aberto.
func _states() -> Dictionary[String, Callable]:
	return {
		"componentes": _gallery,
		"t05-dicas": _prompts,
		"t05-som": func() -> void: _open_options("sound"),
		"t05-som-foco":
		func() -> void:
			(_open_options("sound").find_child("volume_sfx", true, false) as Control).grab_focus(),
		"t05-jogo": func() -> void: _open_options("game"),
		"t05-teclas": func() -> void: _open_options("keys"),
		"t05-controle":
		func() -> void:
			_use_pad(InputDevice.Kind.PLAYSTATION)
			_open_options("keys"),
		"t05-ouvindo":
		func() -> void:
			var screen: OptionsScreen = _open_options("keys")
			screen.keys[&"jump"].grab_focus()
			screen.listen(&"jump"),
		"t05-conflito": _conflict,
		"t05-conflito-controle":
		func() -> void:
			_use_pad(InputDevice.Kind.SWITCH)
			_conflict(),
		"t05-restaurado": func() -> void: _open_options("keys").restore(),
		"t00-licenca": func() -> void: _ui.go(&"license"),
		"t01-menu": func() -> void: pass,
		"t01-menu-sem-ouro":
		func() -> void:
			_gold = 0
			_ui.go(&"menu"),
		"t01-queda-host":
		func() -> void:
			_fake.arena = FAKE_MAIN.FakeArena.new()
			_fake.arena.gold = 100
			_fake.ended.emit(Session.Reason.HOST_LEFT),
		"t01-queda-host-sem-ouro": func() -> void: _fake.ended.emit(Session.Reason.HOST_LEFT),
		"t01-sem-conexao": func() -> void: _fake.ended.emit(Session.Reason.CONNECT_FAILED),
		"t01-recusado": func() -> void: _fake.ended.emit(Session.Reason.REFUSED),
		"t01-sala-caiu": func() -> void: _ui.show_fall(Interface.Fall.DROPPED),
		"t01-sem-biblioteca": func() -> void: _ui.show_fall(Interface.Fall.NO_ADDON),
		"t01-sem-chaves": func() -> void: _ui.show_fall(Interface.Fall.NO_CREDENTIALS),
		"t02-criar": func() -> void: _ui.go(&"create"),
		"t02-criar-sem-internet": _form_error.bind(&"create", EosRoom.Failure.NO_INTERNET),
		"t02-criar-servico": _form_error.bind(&"create", EosRoom.Failure.SERVICE),
		"t02-criar-ocupado": _form_error.bind(&"create", EosRoom.Failure.BUSY),
		"t02-entrar": func() -> void: _ui.go(&"join"),
		"t02-entrar-controle":
		func() -> void:
			_use_pad(InputDevice.Kind.XBOX)
			_ui.go(&"join"),
		"t02-erro-controle":
		func() -> void:
			_use_pad(InputDevice.Kind.XBOX)
			_form_error(&"join", EosRoom.Failure.SAME_PLAYER),
		"t02-codigo-errado": _form_error.bind(&"join", EosRoom.Failure.WRONG_CODE),
		"t02-sala-cheia": _form_error.bind(&"join", EosRoom.Failure.ROOM_FULL),
		"t02-sem-internet": _form_error.bind(&"join", EosRoom.Failure.NO_INTERNET),
		"t02-versoes": _form_error.bind(&"join", EosRoom.Failure.OLD_VERSION),
		"t02-servico": _form_error.bind(&"join", EosRoom.Failure.SERVICE),
		"t02-mesmo-computador": _form_error.bind(&"join", EosRoom.Failure.SAME_PLAYER),
		"t02-espera-criar": _waiting.bind(&"create"),
		"t02-espera-entrar": _waiting.bind(&"join"),
		"t02-lobby-sozinho": _room.bind(1, ["ready"]),
		"t02-lobby-entrando": _room.bind(1, ["ready", "joining"]),
		"t02-lobby-pronto": _room.bind(1, ["ready", "ready", "ready", "ready"]),
		"t02-lobby-desconectado":
		func() -> void:
			_room(1, ["ready", "ready", "ready"])
			_fake.lobby.members.remove_at(2)
			_fake.lobby.changed.emit(),
		"t02-fechar-sala":
		func() -> void:
			_room(1, ["ready", "ready"])
			_ui.screen.back(),
		"t02-codigo-copiado":
		func() -> void:
			_room(1, ["ready"])
			# Sem `copy_code`, que trocaria a área de transferência de quem roda.
			(_ui.screen as LobbyScreen).show_copied(),
		"t02-lobby-convidado": _room.bind(2, ["ready", "ready", "joining"]),
		"t02-partida-em-andamento": _room.bind(2, ["playing", "ready", "playing"]),
		"t03-seguro": _match.bind(Vector2(3, 2), Danger.Level.SAFE),
		"t03-escorregando": _match.bind(Vector2(10, 8), Danger.Level.SLIPPING),
		"t03-virando": _match.bind(Vector2(14, 12), Danger.Level.TIPPING),
		"t03-apontado":
		func() -> void:
			_match(Vector2(3, 2), Danger.Level.SAFE)
			_fake.pings.spots = {2: Vector3(3, 0, 4), 1: Vector3(-5, 0, -2)}
			for id: int in _fake.pings.spots:
				var ring: MeshInstance3D = Pings._ring(Pings.COLORS[id - 1])
				_game.arena.add_child(ring)
				var at: Transform3D = _game.arena.frame(_fake.pings.spots[id])
				ring.transform = at.translated_local(Vector3.UP * Pings.RING_LIFT)
			_fake.pings.pinged.emit(2),
		"t03-vaga":
		func() -> void:
			_match(Vector2(3, 2), Danger.Level.SAFE)
			_fake.lobby.members.pop_back()
			_game.arena.remove_player(4),
		"t03-queda":
		func() -> void:
			_match(Vector2(3, 2), Danger.Level.SAFE)
			_game.arena.players[0].pos = Vector3(14, -3, 6)
			_game.arena.players[0].fallen_for = 0.5,
		"t03-pausa":
		func() -> void:
			_match(Vector2(3, 2), Danger.Level.SAFE)
			(_ui.screen as HudScreen).pause(),
		"t03-sair":
		func() -> void:
			_match(Vector2(3, 2), Danger.Level.SAFE)
			LeaveDialog.open(_ui),
		"t03-sair-convidado":
		func() -> void:
			_match(Vector2(3, 2), Danger.Level.SAFE)
			_fake.lobby.my_id = 2
			LeaveDialog.open(_ui),
		"t04-vitoria": _end.bind(MatchRules.Result.VICTORY, 600),
		"t04-fuga": _end.bind(MatchRules.Result.ESCAPE, 0),
		"t04-derrota": _end.bind(MatchRules.Result.DEFEAT, 50),
	}


## O templo de verdade, com quatro jogadores e a inclinação pedida.
func _match(tilt: Vector2, danger: Danger.Level) -> void:
	_room(1, ["playing", "playing", "playing", "playing"])
	_game.start_round([1, 2, 3, 4], 1)
	# Parado: a captura não pode depender de quanto a simulação andou.
	_game.set_process(false)
	_game.arena.tilt = tilt
	_game.arena.gold = 100
	_game.arena.items[1].state = Cargo.State.DELIVERED
	var places: Array[Vector3] = [
		Vector3(4, 0, 3), Vector3(-3, 0, 5), Vector3(-6, 0, -1), Vector3(1, 0, -5)
	]
	for index: int in 4:
		_game.arena.players[index].pos = places[index]
	_game.sound.danger = danger
	_game.sound.set_process(false)
	_fake.arena = _game.arena
	_fake.sound = _game.sound
	_fake.view = _game.view
	_ui.go(&"hud")
	if danger != Danger.Level.SAFE:
		Options.current.captions = true
		(_ui.screen as HudScreen).show_caption(&"HUD_C_CREAK")


func _end(result: MatchRules.Result, gold: int) -> void:
	_match(Vector2(3, 2), Danger.Level.SAFE)
	_game.arena.result = result
	if result == MatchRules.Result.DEFEAT:
		_game.arena.tilt = Vector2(32, 32).limit_length(45.0)
	elif result == MatchRules.Result.ESCAPE:
		_game.arena.items[1].state = Cargo.State.LOOSE
	else:
		for item: Item in _game.arena.items:
			if item.cargo.kind != Balance.Kind.STATUE:
				item.state = Cargo.State.DELIVERED
	_ui.go(&"result", {"result": result, "gold": gold, "seconds": 5.0})


func _waiting(screen: StringName) -> void:
	_ui.go(screen)
	var form: RoomFormScreen = _ui.screen
	if screen == &"join":
		(form as JoinScreen).field.text_changed.emit("K7M2Q")
	form.call(&"submit")


## O erro chega pelos mesmos sinais de `Main`.
func _form_error(screen: StringName, failure: EosRoom.Failure) -> void:
	if screen == &"join":
		_ui.go(screen)
		(_ui.screen as JoinScreen).field.text = "K7M2Q"
		(_ui.screen as JoinScreen).field.text_changed.emit("K7M2Q")
		(_ui.screen as JoinScreen).submit()
	else:
		_waiting(screen)
	_fake.failed.emit(failure)
	_fake.ended.emit(Session.Reason.CONNECT_FAILED)


## Sala de quatro vista por `me` (1 é o anfitrião), um estado por pessoa.
func _room(me: int, states: Array) -> void:
	var lobby: FAKE_MAIN.FakeLobby = _fake.lobby
	lobby.my_id = me
	lobby.capacity = 4
	lobby.running = states.has("playing")
	lobby.delivered = 1
	lobby.total = 4
	for index: int in states.size():
		var state: String = states[index]
		lobby.put(index + 1, NAMES[index], index, state != "joining", state == "playing")
	Options.current.nickname = NAMES[me - 1]
	_fake.code = "K7M2Q"
	_ui.go(&"lobby")


func _open_options(tab: String) -> OptionsScreen:
	_ui.go(&"options", {"tab": tab})
	return _ui.screen


func _use_pad(kind: InputDevice.Kind) -> void:
	LastDevice.last_used = kind


## Pular recebe a entrada de "Pegar e empurrar".
func _conflict() -> void:
	var screen: OptionsScreen = _open_options("keys")
	screen.listen(&"jump")
	var event: InputEvent = InputEventKey.new()
	if LastDevice.last_used == InputDevice.Kind.KEYBOARD:
		(event as InputEventKey).physical_keycode = KEY_E
		(event as InputEventKey).pressed = true
	else:
		event = InputEventJoypadButton.new()
		(event as InputEventJoypadButton).button_index = JOY_BUTTON_X
		(event as InputEventJoypadButton).pressed = true
	screen._input(event)


## A dica de botão em cada forma: teclado na primeira linha, depois cada controle.
func _prompts() -> void:
	_ui.close()
	var inside: VBoxContainer = UiKit.panel(_ui.get_node("Root"), UiKit.WIDE_WIDTH)
	var keyboard: PackedStringArray = [
		"key:%d" % KEY_E,
		"key:%d" % KEY_SPACE,
		"key:%d" % KEY_CTRL,
		"key:%d" % KEY_PAGEDOWN,
		"mouse:%d" % MOUSE_BUTTON_LEFT,
		"mouse:%d" % MOUSE_BUTTON_MIDDLE,
	]
	_prompt_row(inside, InputDevice.Kind.KEYBOARD, keyboard)
	var buttons: PackedStringArray = []
	for button: int in Prompt.PAD_BUTTONS + [JOY_BUTTON_DPAD_UP, JOY_BUTTON_LEFT_STICK]:
		buttons.append("button:%d" % button)
	for kind: InputDevice.Kind in Prompt.PADS:
		_prompt_row(inside, kind, buttons)


func _prompt_row(parent: Control, kind: InputDevice.Kind, codes: PackedStringArray) -> void:
	_use_pad(kind)
	var line: HFlowContainer = UiKit.row()
	parent.add_child(line)
	for code: String in codes:
		var prompt: Prompt = Prompt.new(&"jump")
		prompt.preview = code
		line.add_child(prompt)


## Os componentes que o menu não usa, para conferir o tema.
func _gallery() -> void:
	_ui.close()
	var root: Control = _ui.get_node("Root")
	var inside: VBoxContainer = UiKit.panel(root, UiKit.WIDE_WIDTH)
	inside.add_child(Segmented.new([[2, "2"], [3, "3"], [4, "4"]], 4))
	var cards: HBoxContainer = HBoxContainer.new()
	inside.add_child(cards)
	var states: Array = [
		PlayerCard.State.READY,
		PlayerCard.State.JOINING,
		PlayerCard.State.GONE,
		PlayerCard.State.WAITING,
		PlayerCard.State.PLAYING,
		PlayerCard.State.FREE
	]
	for index: int in states.size():
		var card: PlayerCard = PlayerCard.new()
		cards.add_child(card)
		if states[index] != PlayerCard.State.FREE:
			card.show_player(states[index], "Maximiliano Neto", index, index == 0, index == 0)
	for kind: Notice.Kind in Notice.ICONS:
		inside.add_child(Notice.new(kind, "HUD_W_SLIP"))
	var line: HFlowContainer = UiKit.row()
	inside.add_child(line)
	var off: Button = UiKit.button("ROOM_START", func() -> void: pass, &"PrimaryButton")
	off.disabled = true
	line.add_child(off)
	line.add_child(UiKit.button("HUD_LEAVE_MATCH", func() -> void: pass, &"DangerButton"))
	var field: LineEdit = LineEdit.new()
	field.placeholder_text = "ROOM_NICK_HINT"
	field.custom_minimum_size.x = 420
	line.add_child(field)
	line.add_child(UiLabel.new("", ["K7M2Q"], &"CodeLabel"))
	(line.get_child(-1) as Label).autowrap_mode = TextServer.AUTOWRAP_OFF


func _ready() -> void:
	var args: Dictionary[String, String] = {
		"state": "t01-menu", "lang": "pt_BR", "text": "100", "size": "1920x1080", "out": ""
	}
	for argument: String in OS.get_cmdline_user_args():
		args[argument.trim_prefix("--").get_slice("=", 0)] = argument.get_slice("=", 1)
	var states: Dictionary[String, Callable] = _states()
	if not states.has(args["state"]) or args["out"] == "":
		printerr("uso: --out=ARQUIVO.png --state=", ",".join(states.keys()))
		get_tree().quit(2)
		return
	# Nunca ler nem gravar as opções e o ouro de quem joga.
	ProgressFile.path = ""
	Options.path = "user://capture_options.cfg"
	DirAccess.remove_absolute(Options.path)
	_game = (load("res://game/main.tscn") as PackedScene).instantiate()
	add_child(_game)
	# A interface daqui é a do dublê, sobre o templo do menu.
	_game.ui.free()
	Options.current.language = args["lang"]
	Options.current.text_scale = args["text"].to_float() / 100.0
	Options.current.apply()
	var window: Window = get_window()
	var wanted: Vector2i = Vector2i(
		args["size"].get_slice("x", 0).to_int(), args["size"].get_slice("x", 1).to_int()
	)
	# Sem borda, para o sistema não encolher a janela do tamanho da tela.
	window.borderless = true
	window.position = DisplayServer.screen_get_position()
	window.size = wanted
	add_child(_fake)
	_ui = Interface.new(_fake, false)
	_ui.gold_reader = func() -> int: return _gold
	add_child(_ui)
	_ui.go(&"menu")
	states[args["state"]].call()
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	await RenderingServer.frame_post_draw
	var image: Image = window.get_texture().get_image()
	var error: Error = image.save_png(args["out"])
	print("captura %s %s pedido %s: %s" % [args["state"], image.get_size(), wanted, args["out"]])
	get_tree().quit(0 if error == OK and image.get_size() == wanted else 1)
