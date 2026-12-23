class_name CreateScreen
extends RoomFormScreen

## T02: criar sala.

var players: Segmented
var create_button: Button

var _count: int = Session.MAX_PLAYERS


func main_focus() -> Control:
	return cancel_button if waiting else create_button


func submit() -> void:
	_ask(&"create_room", _count)


func _render_form() -> void:
	_text("ROOM_CREATE_TITLE", &"TitleLabel")
	_text("ROOM_HOW_MANY")
	var items: Array = range(2, Session.MAX_PLAYERS + 1).map(
		func(count: int) -> Array: return [count, str(count)]
	)
	players = Segmented.new(items, _count)
	players.chosen.connect(func(picked: int) -> void: _count = picked)
	_inside.add_child(players)
	_text("ROOM_CREATE_HINT", &"MutedLabel")
	create_button = UiKit.button("MENU_CREATE", submit, &"PrimaryButton")
	_footer(create_button, "MENU_JOIN_WITH_CODE", &"join")


func _wait_keys() -> Array[String]:
	return ["ROOM_WAIT_CREATE", "ROOM_WAIT_CREATE_TEXT"]


func _connect_error() -> String:
	return "REASON_CONNECT_FAILED"
