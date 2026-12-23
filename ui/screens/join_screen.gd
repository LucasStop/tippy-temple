class_name JoinScreen
extends RoomFormScreen

## T02: entrar com código.

## Cabe o código colado com espaços.
const CODE_LENGTH: int = 11
const LETTERS_IN_LINE: int = 11
const LETTER_SIZE: Vector2 = Vector2(66, 58)

var field: LineEdit
var join_button: Button
## Letras do código na tela, para quem só tem o controle.
var letters: GridContainer
var erase_button: Button

var _code: String = ""
var _hint: Control


func build() -> void:
	super()
	LastDevice.changed.connect(_show_letters.unbind(1))


func main_focus() -> Control:
	if waiting:
		return cancel_button
	return letters.get_child(0) if letters.visible else field


func submit() -> void:
	var code: String = _code.replace(" ", "")
	if code == "":
		main_focus().grab_focus()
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
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	erase_button = UiKit.button("ROOM_CODE_ERASE", _erase)
	var line: HBoxContainer = HBoxContainer.new()
	_inside.add_child(line)
	line.add_child(field)
	line.add_child(erase_button)
	# Com as letras à vista, a dica sobra e o texto a 150% não cabe.
	_text("ROOM_CODE_HINT", &"CaptionLabel")
	_hint = _inside.get_child(-1)
	_build_letters()
	join_button = UiKit.button("ROOM_JOIN_BTN", submit, &"PrimaryButton")
	_footer(join_button, "MENU_CREATE", &"create")


func _build_letters() -> void:
	letters = GridContainer.new()
	letters.columns = LETTERS_IN_LINE
	_inside.add_child(letters)
	for letter: String in EosRoom.ALPHABET:
		letters.add_child(_letter(letter, _add_letter.bind(letter)))
	letters.visible = LastDevice.last_used != InputDevice.Kind.KEYBOARD
	erase_button.visible = letters.visible
	_hint.visible = not letters.visible


func _letter(text: String, action: Callable) -> Button:
	var made: Button = UiKit.button(text, action)
	made.custom_minimum_size = LETTER_SIZE
	return made


func _show_letters() -> void:
	# A tela trocada ainda ouve até o fim do quadro.
	if waiting or not is_inside_tree():
		return
	var pad: bool = LastDevice.last_used != InputDevice.Kind.KEYBOARD
	var focused: Control = get_viewport().gui_get_focus_owner()
	var lost: bool = (
		focused == erase_button or (focused != null and letters.is_ancestor_of(focused))
	)
	letters.visible = pad
	erase_button.visible = pad
	_hint.visible = not pad
	if not pad and lost:
		field.grab_focus()


## Completo o código, o foco vai para o botão de entrar.
func _add_letter(letter: String) -> void:
	var typed: String = _code.replace(" ", "")
	if typed.length() < EosRoom.CODE_LENGTH:
		_set_code(typed + letter)
	if _code.length() == EosRoom.CODE_LENGTH:
		join_button.grab_focus()


func _erase() -> void:
	_set_code(_code.left(-1))


func _set_code(code: String) -> void:
	_code = code
	field.text = code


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
