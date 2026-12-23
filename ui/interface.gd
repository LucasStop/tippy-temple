class_name Interface
extends CanvasLayer

## Única dona de qual tela e qual diálogo estão abertos. `main` é guardado como
## `Node` para que um dublê sirva no lugar do `Main` nos testes e nas capturas.
## As telas são desenhadas para 1080 linhas e a raiz inteira é escalada; o
## `stretch` da janela fica como está, porque o `PixelView` depende do tamanho dela.

## Queda ou falha que abre diálogo sobre o menu.
enum Fall { HOST_LEFT, CONNECT, REFUSED, DROPPED, NO_ADDON, NO_CREDENTIALS }

const THEME: Theme = preload("res://ui/theme.tres")
const DESIGN_HEIGHT: float = 1080.0
## Largura mínima que o desenho precisa: janela estreita encolhe tudo.
const DESIGN_WIDTH: float = 1600.0
## Uma linha por tela.
const SCREENS: Dictionary[StringName, String] = {
	&"license": "res://ui/screens/license_screen.gd",
	&"menu": "res://ui/screens/menu_screen.gd",
	&"create": "res://ui/screens/create_screen.gd",
	&"join": "res://ui/screens/join_screen.gd",
	&"lobby": "res://ui/screens/lobby_screen.gd",
	&"options": "res://ui/screens/options_screen.gd",
	&"hud": "res://ui/screens/hud_screen.gd",
	&"result": "res://ui/screens/result_screen.gd",
}
## Na derrota, o templo termina de virar antes de o painel o cobrir.
const FLIP_SECONDS: float = 1.5
const ENTER_SECONDS: float = 0.2
const ENTER_OFFSET: float = 24.0

var main: Node
var screen: UiScreen
var screen_id: StringName = &""
var dialog: UiDialog
## Os testes e as capturas trocam, para não ler o progresso de quem joga.
var gold_reader: Callable = ProgressFile.gold

var _menu: bool
var _root: Control = Control.new()
var _options: Options = Options.current
var _scale: float = 0.0
var _failure: EosRoom.Failure = EosRoom.Failure.NONE
var _return_focus: Control
## O fim da rodada já foi anunciado, e o ouro dela, gravado.
var _round_over: bool = false


func _init(game: Node, menu: bool) -> void:
	main = game
	_menu = menu
	name = "Interface"
	layer = 1


func _ready() -> void:
	_add_pad_actions()
	add_child(UiSound.new())
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_apply_options()
	_options.changed.connect(_apply_options)
	get_window().size_changed.connect(_fit)
	_fit()
	_connect_main(&"failed", _on_failed)
	_connect_main(&"ended", _on_ended)
	_connect_main(&"round_started", _on_round_started)
	_connect_main(&"round_ended", _on_round_ended)
	if _menu:
		go(&"menu")


func _exit_tree() -> void:
	_options.changed.disconnect(_apply_options)
	get_window().size_changed.disconnect(_fit)
	PlayerInput.blocked = false
	get_window().oversampling_override = 0.0


## Quanto a interface desenhada para 1080 linhas é ampliada nesta janela.
static func scale_for(window: Vector2i) -> float:
	return minf(window.y / DESIGN_HEIGHT, window.x / DESIGN_WIDTH)


## Cópia do tema com o texto maior. Parte sempre do original, para não acumular.
static func theme_for(text_scale: float) -> Theme:
	var scaled: Theme = THEME.duplicate()
	scaled.default_font_size = roundi(THEME.default_font_size * text_scale)
	for type: String in THEME.get_font_size_type_list():
		for item: String in THEME.get_font_size_list(type):
			var size: int = THEME.get_font_size(item, type)
			scaled.set_font_size(item, type, roundi(size * text_scale))
	return scaled


## Troca a tela aberta. Falso, sem mudar nada, se ela ainda não existe.
func go(id: StringName, data: Dictionary = {}) -> bool:
	if not SCREENS.has(id):
		return false
	close()
	screen_id = id
	screen = (load(SCREENS[id]) as GDScript).new()
	screen.ui = self
	screen.data = data
	_root.add_child(screen)
	screen.build()
	_hold_game()
	_enter(screen)
	_focus_main()
	return true


## Fecha a tela e o diálogo.
func close() -> void:
	close_dialog()
	if screen != null:
		_drop(screen)
		screen = null
	screen_id = &""
	_hold_game()


## Sobre a tela aberta, que fica sem foco e sem mouse até o diálogo fechar.
func show_dialog(box: UiDialog) -> void:
	close_dialog()
	_return_focus = get_viewport().gui_get_focus_owner()
	_block_screen(true)
	dialog = box
	dialog.ui = self
	_root.add_child(dialog)
	_hold_game()
	_enter(dialog)
	_focus_main()


func close_dialog() -> void:
	if dialog == null:
		return
	_drop(dialog)
	dialog = null
	_hold_game()
	_block_screen(false)
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	else:
		_focus_main()


## Com tela ou diálogo por cima, o personagem para e a câmera não gira.
func _hold_game() -> void:
	PlayerInput.blocked = dialog != null or (screen != null and screen_id != &"hud")


## Esc ou B. Falso quando não há o que voltar, e o evento segue para o jogo.
func back() -> bool:
	if dialog != null:
		dialog.back()
		return true
	return screen != null and screen.back()


func saved_gold() -> int:
	return gold_reader.call()


## `gold` só vale em `HOST_LEFT`, quando a partida interrompida guardou ouro.
func show_fall(kind: Fall, gold: int = -1) -> void:
	show_dialog(FallDialog.create(self, kind, gold))


func _input(event: InputEvent) -> void:
	# Um clique no vazio solta o foco: a primeira direção o devolve.
	if get_viewport().gui_get_focus_owner() != null or (screen == null and dialog == null):
		return
	for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept"]:
		if event.is_action_pressed(action):
			# No HUD não há o que focar, e a direção segue para o jogo.
			if _focus_main():
				get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and back():
		UiSound.ring(&"back")
		get_viewport().set_input_as_handled()


## A Godot só dá direção ao controle nas ações `ui_*`: falta confirmar e voltar.
func _add_pad_actions() -> void:
	var buttons: Dictionary[StringName, JoyButton] = {
		&"ui_accept": JOY_BUTTON_A, &"ui_cancel": JOY_BUTTON_B
	}
	for action: StringName in buttons:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.device = Controls.ANY_GAMEPAD
		event.button_index = buttons[action]
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)


func _fit() -> void:
	var window: Vector2i = get_window().size
	# Minimizada, a janela pode não ter tamanho.
	if window.x <= 0 or window.y <= 0:
		return
	_scale = scale_for(window)
	_root.scale = Vector2(_scale, _scale)
	_root.size = Vector2(window) / _scale
	# Sem isto as letras seriam desenhadas no tamanho de 1080 e depois esticadas.
	get_window().oversampling_override = _scale


func _apply_options() -> void:
	_root.theme = theme_for(_options.text_scale)


func _connect_main(event: StringName, handler: Callable) -> void:
	if main.has_signal(event):
		main.connect(event, handler)


func _enter(control: Control) -> void:
	if _options.reduce_motion:
		return
	control.modulate.a = 0.0
	control.position.y = ENTER_OFFSET
	var tween: Tween = control.create_tween().set_parallel()
	tween.tween_property(control, "modulate:a", 1.0, ENTER_SECONDS)
	tween.tween_property(control, "position:y", 0.0, ENTER_SECONDS)


func _drop(control: Control) -> void:
	_root.remove_child(control)
	control.queue_free()


func _block_screen(blocked: bool) -> void:
	if screen == null:
		return
	var inherit: Control.FocusBehaviorRecursive = Control.FOCUS_BEHAVIOR_INHERITED
	screen.focus_behavior_recursive = (Control.FOCUS_BEHAVIOR_DISABLED if blocked else inherit)


func _focus_main() -> bool:
	var target: Control = null
	if dialog != null:
		target = dialog.main_focus()
	elif screen != null:
		target = screen.main_focus()
	if target != null:
		target.grab_focus()
	return target != null


func _on_failed(failure: EosRoom.Failure) -> void:
	_failure = failure


func _on_ended(reason: Session.Reason) -> void:
	var failure: EosRoom.Failure = _failure
	_failure = EosRoom.Failure.NONE
	if reason == Session.Reason.LEFT or failure == EosRoom.Failure.CANCELED:
		return
	# Quem está preenchendo o formulário mostra o erro ali mesmo.
	if screen != null and screen.handle_end(failure, reason):
		_open_menu()
		return
	# Antes de voltar ao menu, que libera o templo.
	var gold: int = _abandoned_gold() if reason == Session.Reason.HOST_LEFT else -1
	_open_menu()
	go(&"menu")
	show_fall(FallDialog.kind_of(failure, reason), gold)


## Adiado: o aviso vem de dentro da sessão, que `open_menu` desmonta.
func _open_menu() -> void:
	main.call_deferred(&"open_menu")


## O que a partida interrompida guardou: conta como derrota (GDD). Partida já
## acabada foi gravada no fim dela, e no lobby não há partida.
func _abandoned_gold() -> int:
	var arena: Object = main.get(&"arena")
	# O fim anunciado pode chegar antes do estado que o confirma.
	if arena == null or _round_over or arena.get(&"result") != MatchRules.Result.NONE:
		return -1
	var gold: int = MatchRules.payout_of(MatchRules.Result.DEFEAT, arena.get(&"gold"))
	return gold if gold > 0 else -1


func _on_round_started(_round: int) -> void:
	_round_over = false
	# O menu não abre partida: ali o templo é só o fundo.
	if screen_id != &"menu":
		go(&"hud")


func _on_round_ended(result: MatchRules.Result, gold: int) -> void:
	_round_over = true
	var arena: Object = main.get(&"arena")
	var seconds: float = Balance.new().restart_after
	if result == MatchRules.Result.DEFEAT:
		await get_tree().create_timer(FLIP_SECONDS).timeout
		seconds -= FLIP_SECONDS
		# Quem saiu nesse meio-tempo, ou já joga a próxima, não vê mais este fim.
		var gone: bool = not is_instance_valid(arena) or main.get(&"arena") != arena
		if gone or not _round_over or screen_id == &"menu":
			return
	go(&"result", {"result": result, "gold": gold, "seconds": seconds})
