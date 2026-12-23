class_name LobbyScreen
extends UiScreen

## T02: a sala de espera, do anfitrião, do convidado e de quem chegou com a
## partida em andamento. A lista é a `GameLobby`; a tela só guarda o lugar de cada
## um, para mostrar quem caiu até a vaga ser ocupada.

## Largura do campo de apelido.
const NICK_WIDTH: float = 640.0

var title: UiLabel
var copy_button: Button
var start_button: Button
var leave_button: Button
var nickname: LineEdit
var status: UiLabel
var cards: HBoxContainer

## Por vaga: `{id, nickname, look, gone}`, ou vazio se ninguém passou por ela.
var _seats: Array[Dictionary] = []
var _lobby: GameLobby
var _spinner: Spinner = Spinner.new()
var _running_text: UiLabel
var _relics: UiLabel
var _code_row: HFlowContainer
var _code: UiLabel
var _sent: String = ""
var _had_code: bool = false


func build() -> void:
	_lobby = ui.main.get(&"lobby")
	var inside: VBoxContainer = UiKit.panel(self, UiKit.WIDE_WIDTH)
	inside.theme_type_variation = &""
	_build_head(inside)
	cards = HBoxContainer.new()
	inside.add_child(cards)
	_build_nickname(inside)
	status = UiLabel.new()
	inside.add_child(status)
	var line: HFlowContainer = UiKit.row()
	inside.add_child(line)
	start_button = UiKit.button("ROOM_START", _start, &"PrimaryButton")
	line.add_child(start_button)
	leave_button = UiKit.button("ROOM_LEAVE_ROOM", ask_to_leave)
	line.add_child(leave_button)
	_lobby.changed.connect(refresh)
	refresh()


func _exit_tree() -> void:
	# Ao fechar o jogo a lista pode ir embora antes da tela.
	if is_instance_valid(_lobby):
		_lobby.changed.disconnect(refresh)
	_send_nickname()


func main_focus() -> Control:
	if not _hosting():
		return nickname
	return copy_button if start_button.disabled else start_button


func back() -> bool:
	ask_to_leave()
	return true


## Sair fecha a sala do anfitrião: com gente dentro, confirma antes.
func ask_to_leave() -> void:
	if not _hosting() or _lobby.members.size() < 2:
		leave()
		return
	var body: String = "ROOM_CLOSE_TEXT"
	var box: UiDialog = UiDialog.new("ROOM_CLOSE_ASK", body, [], Notice.Kind.WARNING)
	box.add_action("ROOM_STAY", Callable(), &"PrimaryButton")
	box.add_action("ROOM_CLOSE_ROOM", leave, &"DangerButton")
	ui.show_dialog(box)


func leave() -> void:
	# Antes de sair, para o menu não gravar o apelido pela metade.
	_send_nickname()
	ui.main.call(&"open_menu")
	ui.go(&"menu")


func copy_code() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(ui.main.call(&"room_code"))
		show_copied()


func show_copied() -> void:
	copy_button.text = "ROOM_COPIED"


func refresh() -> void:
	var me: GameLobby.Member = _lobby.me()
	# Saindo da sala a lista é zerada antes de a tela trocar.
	if me == null:
		return
	var hosting: bool = _hosting()
	var late: bool = _late()
	var was_startable: bool = not start_button.disabled
	_show_head(hosting, late)
	_show_cards(late)
	var can: bool = hosting and ui.main.call(&"can_start")
	start_button.visible = hosting
	start_button.disabled = not can
	leave_button.text = "ROOM_CLOSE_ROOM" if hosting else "ROOM_LEAVE_ROOM"
	status.visible = not late
	if hosting:
		status.show_text("ROOM_CAN_START" if can else "ROOM_NEED_MORE")
		status.theme_type_variation = &"SuccessLabel" if can else &"MutedLabel"
		_move_focus(was_startable, can)
		if can and not was_startable:
			UiSound.ring(&"ready")
	else:
		status.show_text("ROOM_WAIT_HOST")
		status.theme_type_variation = &"MutedLabel"


func _process(_delta: float) -> void:
	if _lobby.me() == null or not _hosting():
		return
	# A Epic desfez a sala: o código some e ninguém mais entra.
	var code: String = ui.main.call(&"room_code")
	if code != "":
		_had_code = true
	elif _had_code:
		_had_code = false
		leave()
		ui.show_fall(Interface.Fall.DROPPED)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _lobby != null:
		refresh()


## O anfitrião é sempre o 1.
func _hosting() -> bool:
	var me: GameLobby.Member = _lobby.me()
	return me != null and me.id == 1


## Chegou com a partida em andamento e espera a próxima.
func _late() -> bool:
	var me: GameLobby.Member = _lobby.me()
	return _lobby.running and me != null and not me.playing and not _hosting()


func _build_head(inside: VBoxContainer) -> void:
	var line: HFlowContainer = UiKit.row()
	inside.add_child(line)
	line.add_child(_spinner)
	title = UiLabel.new("ROOM_LOBBY", [], &"TitleLabel")
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(title)
	_running_text = UiLabel.new("ROOM_RUNNING_TEXT")
	inside.add_child(_running_text)
	_relics = UiLabel.new("HUD_RELICS", [0, 0], &"MutedLabel")
	inside.add_child(_relics)
	_code_row = UiKit.row()
	inside.add_child(_code_row)
	var block: VBoxContainer = UiKit.column(&"TightColumn")
	_code_row.add_child(block)
	var label: UiLabel = UiLabel.new("ROOM_CODE_LABEL", [], &"CaptionLabel")
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	block.add_child(label)
	_code = UiLabel.new("", [""], &"CodeLabel")
	_code.autowrap_mode = TextServer.AUTOWRAP_OFF
	block.add_child(_code)
	copy_button = UiKit.button("ROOM_COPY", copy_code)
	copy_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_code_row.add_child(copy_button)


func _build_nickname(inside: VBoxContainer) -> void:
	var block: VBoxContainer = UiKit.column(&"TightColumn")
	block.custom_minimum_size.x = NICK_WIDTH
	block.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inside.add_child(block)
	block.add_child(UiLabel.new("ROOM_NICK"))
	nickname = UiKit.text_field()
	nickname.max_length = Options.NICKNAME_LENGTH
	nickname.placeholder_text = "ROOM_NICK_HINT"
	_sent = Options.current.nickname
	nickname.text = _sent
	nickname.text_submitted.connect(func(_text: String) -> void: _send_nickname())
	nickname.focus_exited.connect(_send_nickname)
	block.add_child(nickname)


func _send_nickname() -> void:
	# Ao fechar o jogo o `Main` também pode ir antes da tela.
	if nickname.text == _sent or not is_instance_valid(ui.main):
		return
	_sent = nickname.text
	ui.main.call(&"set_nickname", _sent)


func _start() -> void:
	ui.main.call(&"start_match")


func _show_head(hosting: bool, late: bool) -> void:
	_spinner.visible = late
	_running_text.visible = late
	_relics.visible = late
	_relics.show_text("HUD_RELICS", [_lobby.delivered, _lobby.total])
	_code_row.visible = hosting
	if hosting:
		_code.show_text("", [ui.main.call(&"room_code")])
	if late:
		title.show_text("ROOM_RUNNING")
	elif hosting:
		title.show_text("ROOM_LOBBY")
	else:
		title.show_text("ROOM_LOBBY_GUEST", [_host_name()])


func _host_name() -> String:
	var host: GameLobby.Member = _lobby.find(1)
	if host == null:
		return ""
	if host.nickname != "":
		return host.nickname
	return tr(PlayerCard.CHARACTERS[clampi(host.look, 0, PlayerCard.CHARACTERS.size() - 1)])


func _show_cards(late: bool) -> void:
	_seat_members()
	while cards.get_child_count() < _seats.size():
		cards.add_child(PlayerCard.new())
	var me: int = _lobby.me().id
	for index: int in _seats.size():
		var card: PlayerCard = cards.get_child(index)
		var seat: Dictionary = _seats[index]
		if seat.is_empty():
			card.show_free()
			continue
		var state: PlayerCard.State = PlayerCard.State.GONE
		if not seat["gone"]:
			state = _state_of(_lobby.find(seat["id"]), late)
		card.show_player(state, seat["nickname"], seat["look"], seat["id"] == me, seat["id"] == 1)


func _state_of(member: GameLobby.Member, late: bool) -> PlayerCard.State:
	if not member.ready:
		return PlayerCard.State.JOINING
	if not late:
		return PlayerCard.State.READY
	return PlayerCard.State.PLAYING if member.playing else PlayerCard.State.WAITING


## Cada um fica na sua vaga; quem entra ocupa uma livre antes da de quem caiu.
func _seat_members() -> void:
	while _seats.size() < _lobby.capacity:
		_seats.append({})
	for seat: Dictionary in _seats:
		if not seat.is_empty():
			seat["gone"] = _lobby.find(seat["id"]) == null
	for member: GameLobby.Member in _lobby.members:
		var at: int = _seat_of(member.id)
		var data_now: Dictionary = {
			"id": member.id, "nickname": member.nickname, "look": member.look, "gone": false
		}
		if at < 0:
			_seats.append(data_now)
		else:
			_seats[at] = data_now


func _seat_of(id: int) -> int:
	var free: int = -1
	var left: int = -1
	for index: int in _seats.size():
		var seat: Dictionary = _seats[index]
		if seat.is_empty():
			free = index if free < 0 else free
		elif seat["id"] == id:
			return index
		elif seat["gone"]:
			left = index if left < 0 else left
	return free if free >= 0 else left


## Começar ganha o foco quando libera, sem tirá-lo de quem escreve o apelido.
func _move_focus(was_startable: bool, can: bool) -> void:
	if not is_inside_tree():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if can and not was_startable and focused == copy_button:
		start_button.grab_focus()
	elif not can and focused == start_button:
		copy_button.grab_focus()
