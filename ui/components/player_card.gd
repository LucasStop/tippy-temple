class_name PlayerCard
extends PanelContainer

## Um lugar da sala. Recebe dados soltos, não o membro do lobby, para servir ao
## lobby e ao fim da partida.

## `NONE` é o cartão sem selo, do fim da partida.
enum State { FREE, JOINING, READY, GONE, PLAYING, WAITING, NONE }

## Na ordem de entrada: cartógrafa, mergulhador, cozinheira, carteiro.
const SYMBOLS: Array[String] = ["compass", "bubble", "pot", "envelope"]
const CHARACTERS: Array[String] = ["CHAR_CARTOGRAPHER", "CHAR_DIVER", "CHAR_COOK", "CHAR_CARRIER"]
const BADGES: Dictionary[State, Array] = {
	State.JOINING: ["ROOM_JOINING", &""],
	State.READY: ["ROOM_READY", &"SuccessLabel"],
	State.GONE: ["ROOM_GONE", &"DangerLabel"],
	State.PLAYING: ["ROOM_IN_MATCH", &""],
	State.WAITING: ["ROOM_WAITING", &"WarningLabel"],
}

var state: State = State.FREE

var _inside: VBoxContainer = UiKit.column(&"TightColumn")


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_inside)
	show_free()


func show_free() -> void:
	_clear(State.FREE)
	theme_type_variation = &"CardEmpty"
	_inside.add_child(PixelIcon.new("free", UiKit.ICON_LARGE))
	_inside.add_child(UiLabel.new("ROOM_FREE", [], &"NameLabel"))
	_inside.add_child(UiLabel.new("ROOM_FREE_HINT", [], &"CaptionLabel"))


func show_player(
	new_state: State, nickname: String, look: int, me: bool = false, host: bool = false
) -> void:
	_clear(new_state)
	theme_type_variation = &"CardGone" if new_state == State.GONE else &"Card"
	var index: int = clampi(look, 0, SYMBOLS.size() - 1)
	_inside.add_child(PixelIcon.new(SYMBOLS[index], UiKit.ICON_LARGE))
	# Sem apelido, o nome é o do personagem.
	var named: String = "" if nickname != "" else CHARACTERS[index]
	_inside.add_child(UiLabel.new(named, [nickname], &"NameLabel"))
	_inside.add_child(UiLabel.new(CHARACTERS[index], [], &"CaptionLabel"))
	if me or host:
		var who: String = "ROOM_YOU_HOST" if me and host else ("ROOM_YOU" if me else "ROOM_HOST")
		_inside.add_child(UiLabel.new(who, [], &"CaptionLabel"))
	if BADGES.has(new_state):
		_add_badge(new_state)


func _add_badge(badge: State) -> void:
	var line: HFlowContainer = UiKit.row()
	line.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_inside.add_child(line)
	if badge == State.JOINING:
		line.add_child(Spinner.new())
	elif badge == State.GONE:
		line.add_child(PixelIcon.new("error"))
	elif badge == State.READY:
		line.add_child(PixelIcon.new("ok"))
	var text: UiLabel = UiLabel.new(BADGES[badge][0], [], BADGES[badge][1])
	text.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(text)


func _clear(new_state: State) -> void:
	state = new_state
	for child: Node in _inside.get_children():
		_inside.remove_child(child)
		child.queue_free()
