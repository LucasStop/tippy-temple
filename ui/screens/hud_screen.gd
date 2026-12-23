class_name HudScreen
extends UiScreen

## T03: relíquias, nível de bolha e avisos. Só lê o estado que todos os lados têm.
## Nada aqui pega o mouse, que serve para apontar. `data.paused` já abre a pausa,
## na volta das opções.

const PINGED_SECONDS: float = 4.0
const LEFT_SECONDS: float = 5.0
const CAPTION_SECONDS: float = 3.0
const NOTICES_WIDTH: float = 820.0
const MARGIN: float = 48.0
const NOTICES_GAP: float = 16.0

var score: PanelContainer
var relics: UiLabel
var gold: UiLabel
var level: BubbleLevel = BubbleLevel.new()
var vacancy: PanelContainer
var code: UiLabel
var caption: PanelContainer
var caption_text: UiLabel
## Avisos à vista, pelo assunto.
var notices: Dictionary[StringName, Notice] = {}
var pins: Dictionary[int, PingPin] = {}

var _list: VBoxContainer = UiKit.column(&"TightColumn")
## Quanto falta para um aviso passageiro sumir.
var _left: Dictionary[StringName, float] = {}
var _caption_left: float = 0.0
## Quem estava na partida, para dizer o nome de quem saiu.
var _names: Dictionary[int, String] = {}


func build() -> void:
	_build_score()
	add_child(level)
	_corner(level, Control.PRESET_BOTTOM_LEFT)
	_build_vacancy()
	_build_caption()
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.custom_minimum_size.x = NOTICES_WIDTH
	add_child(_list)
	_list.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_list.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ui.main.pings.pinged.connect(_on_pinged)
	if ui.main.sound != null:
		ui.main.sound.captioned.connect(show_caption)
	_process(0.0)
	for box: Node in get_children():
		_let_clicks_through(box as Control)
	if data.get("paused", false):
		pause()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	get_viewport().set_input_as_handled()
	if ui.dialog != null:
		UiSound.ring(&"back")
		ui.dialog.back()
	else:
		UiSound.ring(&"confirm")
		pause()


## Só para quem apertou: a partida segue.
func pause() -> void:
	var box: UiDialog = UiDialog.new("HUD_PAUSED", "HUD_PAUSED_TEXT", [], Notice.Kind.INFO)
	box.add_action("HUD_RESUME", Callable(), &"PrimaryButton")
	var back_here: Dictionary = {"from": &"hud", "from_data": {"paused": true}}
	box.add_action("MENU_OPEN_OPTIONS", ui.go.bind(&"options", back_here))
	box.add_action("HUD_LEAVE_MATCH", LeaveDialog.open.bind(ui, pause), &"DangerButton")
	ui.show_dialog(box)


func show_caption(key: StringName) -> void:
	# A tela trocada ainda ouve até o fim do quadro.
	if not is_inside_tree() or not Options.current.captions:
		return
	caption_text.show_text(key)
	caption.show()
	_caption_left = CAPTION_SECONDS


func _process(delta: float) -> void:
	var arena: Arena = ui.main.arena
	if arena == null:
		return
	var delivered: int = 0
	for item: Item in arena.items:
		delivered += int(item.state == Cargo.State.DELIVERED)
	_write(relics, [delivered, Arena.relics_in(arena.balance)])
	_write(gold, [arena.gold])
	var danger: Danger.Level = Danger.Level.SAFE
	if ui.main.sound != null:
		danger = ui.main.sound.danger
	var limit: float = arena.balance.limit_at(arena.elapsed)
	# O som se cala com o resultado, mas o templo ainda está virando na tela.
	var lost: bool = arena.result == MatchRules.Result.DEFEAT
	level.show_tilt(arena.tilt, limit, ui.main.view.yaw(), Danger.Level.TIPPING if lost else danger)
	_toggle(&"slip", danger == Danger.Level.SLIPPING, Notice.Kind.WARNING, "HUD_W_SLIP")
	_toggle(&"tip", danger == Danger.Level.TIPPING, Notice.Kind.ERROR, "HUD_W_TIP")
	_watch_players(arena)
	_watch_vacancy()
	_place_pins(arena)
	_expire(delta)
	# Os painéis do alto crescem com o tamanho do texto; os avisos ficam abaixo deles.
	_list.offset_top = maxf(score.get_rect().end.y, vacancy.get_rect().end.y) + NOTICES_GAP


func _watch_players(arena: Arena) -> void:
	var me: Player = arena.player_with(multiplayer.get_unique_id())
	var fell: bool = me != null and me.place() == Walker.Place.FALLEN
	var wait: int = ceili(arena.balance.respawn_after - me.fallen_for) if fell else 0
	_toggle(&"fell", fell, Notice.Kind.WARNING, "HUD_FELL", [wait])
	var here: Array[int] = []
	for player: Player in arena.players:
		here.append(player.id)
		var member: GameLobby.Member = ui.main.lobby.find(player.id)
		# Quem sai deixa a lista da sala antes de sair do templo.
		if member != null or not _names.has(player.id):
			_names[player.id] = _name_of(member, player.look)
	for id: int in _names.keys():
		if id not in here:
			_flash("left%d" % id, LEFT_SECONDS, "HUD_LEFT", [_names[id]])
			_names.erase(id)


func _name_of(member: GameLobby.Member, look: int) -> String:
	if member != null and member.nickname != "":
		return member.nickname
	return tr(PlayerCard.CHARACTERS[look])


func _watch_vacancy() -> void:
	var lobby: GameLobby = ui.main.lobby
	var open: String = ui.main.room_code()
	vacancy.visible = open != "" and lobby.members.size() < lobby.capacity
	_write(code, [open])


func _on_pinged(id: int) -> void:
	if not is_inside_tree():
		return
	UiSound.ring(&"ready")
	show_caption(&"HUD_C_PING")
	if id != multiplayer.get_unique_id():
		_flash("ping%d" % id, PINGED_SECONDS, "HUD_PINGED", [_names.get(id, "")])


func _place_pins(arena: Arena) -> void:
	var spots: Dictionary[int, Vector3] = ui.main.pings.spots
	for id: int in pins.keys():
		if not spots.has(id) or arena.player_with(id) == null:
			pins[id].queue_free()
			pins.erase(id)
	var to_here: Transform2D = get_global_transform_with_canvas().affine_inverse()
	for id: int in spots:
		var player: Player = arena.player_with(id)
		if player == null:
			continue
		if not pins.has(id):
			pins[id] = PingPin.new(player.look)
			add_child(pins[id])
			# Atrás dos painéis.
			move_child(pins[id], 0)
		pins[id].position = to_here * ui.main.view.on_screen(arena.frame(spots[id]).origin)


func _toggle(id: StringName, on: bool, kind: Notice.Kind, key: String, args: Array = []) -> void:
	if not on:
		if notices.has(id):
			notices[id].queue_free()
			notices.erase(id)
		return
	if not notices.has(id):
		# O perigo já tem o próprio alarme.
		notices[id] = Notice.new(kind, key, args, true)
		_list.add_child(notices[id])
		_let_clicks_through(notices[id])
	_write(notices[id].label, args)


func _flash(id: StringName, seconds: float, key: String, args: Array) -> void:
	_toggle(id, true, Notice.Kind.INFO, key, args)
	_left[id] = seconds


func _expire(delta: float) -> void:
	for id: StringName in _left.keys():
		_left[id] -= delta
		if _left[id] <= 0.0:
			_left.erase(id)
			_toggle(id, false, Notice.Kind.INFO, "")
	_caption_left -= delta
	if _caption_left <= 0.0:
		caption.hide()


## A cada quadro, só refaz a frase que mudou.
func _write(label: UiLabel, args: Array) -> void:
	if label.args != args:
		label.show_text(label.key, args)


## O mouse aponta lugares também por baixo do HUD.
func _let_clicks_through(box: Control) -> void:
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for inside: Node in box.find_children("*", "Control", true, false):
		(inside as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_score() -> void:
	score = _panel()
	var inside: VBoxContainer = UiKit.column(&"TightColumn")
	score.add_child(inside)
	var line: HBoxContainer = HBoxContainer.new()
	inside.add_child(line)
	line.add_child(PixelIcon.new("vase", UiKit.ICON_LARGE))
	relics = _one_line("HUD_RELICS", [0, 0])
	line.add_child(relics)
	gold = _one_line("HUD_GOLD", [0])
	inside.add_child(gold)
	_corner(score, Control.PRESET_TOP_LEFT)


func _build_vacancy() -> void:
	vacancy = _panel()
	var inside: VBoxContainer = UiKit.column(&"TightColumn")
	vacancy.add_child(inside)
	inside.add_child(_one_line("HUD_VACANCY", []))
	code = _one_line("", [""])
	code.theme_type_variation = &"CodeLabel"
	inside.add_child(code)
	_corner(vacancy, Control.PRESET_TOP_RIGHT)
	vacancy.hide()


func _build_caption() -> void:
	caption = _panel()
	caption_text = _one_line("", [""])
	caption.add_child(caption_text)
	_corner(caption, Control.PRESET_BOTTOM_RIGHT)
	caption.hide()


func _panel() -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(made)
	return made


func _one_line(key: String, args: Array) -> UiLabel:
	var made: UiLabel = UiLabel.new(key, args)
	made.autowrap_mode = TextServer.AUTOWRAP_OFF
	return made


## Encosta no canto, a `MARGIN` das bordas, e cresce para dentro.
func _corner(box: Control, preset: Control.LayoutPreset) -> void:
	box.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	var right: bool = preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT]
	var bottom: bool = preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN if bottom else Control.GROW_DIRECTION_END
