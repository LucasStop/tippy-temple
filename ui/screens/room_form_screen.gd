class_name RoomFormScreen
extends UiScreen

## Base de criar e entrar (T02): o formulário, a espera pela sala e o erro, que
## fica no próprio formulário.

## Vazia sem erro.
var error_key: String = ""
var waiting: bool = false
var cancel_button: Button

var _lobby: GameLobby
var _inside: VBoxContainer


func build() -> void:
	_lobby = ui.main.get(&"lobby")
	_lobby.changed.connect(_on_lobby_changed)
	_inside = UiKit.panel(self, UiKit.FORM_WIDTH)
	_render()


func _exit_tree() -> void:
	# Ao fechar o jogo a lista pode ir embora antes da tela.
	if is_instance_valid(_lobby):
		_lobby.changed.disconnect(_on_lobby_changed)


func back() -> bool:
	if waiting:
		cancel()
	else:
		ui.go(&"menu")
	return true


func cancel() -> void:
	# Antes, para o que `open_menu` disparar não valer como resposta.
	waiting = false
	ui.main.call(&"open_menu")
	_show_state()


func handle_end(failure: EosRoom.Failure, reason: Session.Reason) -> bool:
	# Sem biblioteca ou chaves não há o que tentar, e a queda do anfitrião tira da sala.
	var to_menu: bool = (
		failure in [EosRoom.Failure.NO_ADDON, EosRoom.Failure.NO_CREDENTIALS]
		or reason == Session.Reason.HOST_LEFT
	)
	if not waiting or to_menu:
		return false
	waiting = false
	if failure != EosRoom.Failure.NONE:
		error_key = GameTexts.FAILURES[failure]
	elif reason == Session.Reason.REFUSED:
		error_key = "ERR_FULL"
	else:
		error_key = _connect_error()
	_show_state()
	return true


## Chama `Main`. A espera vem antes: a falha pode sair de dentro da própria chamada.
func _ask(method: StringName, argument: Variant) -> void:
	error_key = ""
	waiting = true
	_show_state()
	ui.main.call(method, argument)


func _show_state() -> void:
	_render()
	var target: Control = main_focus()
	if target != null and ui.dialog == null:
		target.grab_focus()


func _render() -> void:
	for child: Node in _inside.get_children():
		_inside.remove_child(child)
		child.queue_free()
	cancel_button = null
	if waiting:
		_render_waiting()
	else:
		_render_form()


func _render_waiting() -> void:
	var line: HFlowContainer = UiKit.row()
	_inside.add_child(line)
	line.add_child(Spinner.new())
	var title: UiLabel = UiLabel.new(_wait_keys()[0], [], &"TitleLabel")
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(title)
	_inside.add_child(UiLabel.new(_wait_keys()[1]))
	cancel_button = UiKit.button("COMMON_CANCEL", cancel)
	cancel_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_inside.add_child(cancel_button)


## Texto alinhado à esquerda, como no formulário do protótipo.
func _text(key: String, variation: StringName = &"") -> void:
	var made: UiLabel = UiLabel.new(key, [], variation)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_inside.add_child(made)


## Erro, botões principal e voltar, e o atalho para o outro formulário.
func _footer(submit: Button, other_key: String, other: StringName) -> void:
	if error_key != "":
		_inside.add_child(Notice.new(Notice.Kind.ERROR, error_key))
	var line: HFlowContainer = HFlowContainer.new()
	_inside.add_child(line)
	line.add_child(submit)
	line.add_child(UiKit.button("COMMON_BACK", ui.go.bind(&"menu")))
	var shortcut: Button = UiKit.button(other_key, ui.go.bind(other))
	shortcut.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_inside.add_child(shortcut)


func _on_lobby_changed() -> void:
	if waiting and _lobby.me() != null:
		waiting = false
		ui.go(&"lobby")


func _render_form() -> void:
	pass


## Título e texto da espera.
func _wait_keys() -> Array[String]:
	return ["", ""]


## O ENet, só de teste, falha sem dizer o motivo.
func _connect_error() -> String:
	return ""
