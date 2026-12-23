class_name JoinScreen
extends RoomFormScreen

## T02: entrar com código.

## Cabe o código colado com espaços.
const CODE_LENGTH: int = 11

var field: LineEdit
var join_button: Button

var _code: String = ""


func main_focus() -> Control:
	return cancel_button if waiting else field


func submit() -> void:
	var code: String = _code.replace(" ", "")
	if code == "":
		field.grab_focus()
		return
	_ask(&"join_room", code)


func _render_form() -> void:
	_text("ROOM_JOIN_TITLE", &"TitleLabel")
	_text("ROOM_CODE_LABEL")
	field = UiKit.text_field()
	var wrong: bool = error_key == GameTexts.FAILURES[EosRoom.Failure.WRONG_CODE]
	field.theme_type_variation = &"CodeErrorLineEdit" if wrong else &"CodeLineEdit"
	field.max_length = CODE_LENGTH
	field.text = _code
	field.caret_column = _code.length()
	field.text_changed.connect(_on_typed)
	field.text_submitted.connect(func(_text_typed: String) -> void: submit())
	_inside.add_child(field)
	_text("ROOM_CODE_HINT", &"CaptionLabel")
	join_button = UiKit.button("ROOM_JOIN_BTN", submit, &"PrimaryButton")
	_footer(join_button, "MENU_CREATE", &"create")


func _on_typed(text: String) -> void:
	_code = text.to_upper()
	if _code != text:
		var caret: int = field.caret_column
		field.text = _code
		field.caret_column = caret


func _wait_keys() -> Array[String]:
	return ["ROOM_WAIT_JOIN", "ROOM_WAIT_JOIN_TEXT"]


func _connect_error() -> String:
	return "DLG_CONNECT_TEXT"
