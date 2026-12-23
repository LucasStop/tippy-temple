class_name Prompt
extends PixelIcon

## Dica de botão: o ícone da ação no último aparelho usado, com a tecla atual.
## Sem ícone próprio, a tecla de uma letra vai sobre `key_blank` e o resto vira
## uma tecla com o nome por extenso.

const PADS: Dictionary[InputDevice.Kind, Array] = {
	InputDevice.Kind.XBOX:
	["xbox_a", "xbox_b", "xbox_x", "xbox_y", "xbox_back", "xbox_start", "xbox_lb", "xbox_rb"],
	InputDevice.Kind.PLAYSTATION:
	[
		"ps_cross",
		"ps_circle",
		"ps_square",
		"ps_triangle",
		"ps_share",
		"ps_options",
		"ps_l1",
		"ps_r1"
	],
	# Por posição: no Switch, A e B (e X e Y) ficam trocados em relação ao Xbox.
	InputDevice.Kind.SWITCH:
	[
		"switch_b",
		"switch_a",
		"switch_y",
		"switch_x",
		"switch_minus",
		"switch_plus",
		"switch_l",
		"switch_r"
	],
}
## Na mesma ordem das listas de `PADS`.
const PAD_BUTTONS: Array[int] = [
	JOY_BUTTON_A,
	JOY_BUTTON_B,
	JOY_BUTTON_X,
	JOY_BUTTON_Y,
	JOY_BUTTON_BACK,
	JOY_BUTTON_START,
	JOY_BUTTON_LEFT_SHOULDER,
	JOY_BUTTON_RIGHT_SHOULDER,
]
const DPAD: Dictionary[int, String] = {
	JOY_BUTTON_DPAD_UP: "pad_dpad_up",
	JOY_BUTTON_DPAD_DOWN: "pad_dpad_down",
	JOY_BUTTON_DPAD_LEFT: "pad_dpad_left",
	JOY_BUTTON_DPAD_RIGHT: "pad_dpad_right",
}
const START_NAMES: Dictionary[InputDevice.Kind, String] = {
	InputDevice.Kind.PLAYSTATION: "Options", InputDevice.Kind.SWITCH: "+"
}
const KEY_ICONS: Dictionary[int, String] = {
	KEY_CTRL: "key_ctrl",
	KEY_SHIFT: "key_shift",
	KEY_SPACE: "key_space",
	KEY_ENTER: "key_enter",
	KEY_ESCAPE: "key_esc",
	KEY_UP: "key_up",
	KEY_DOWN: "key_down",
	KEY_LEFT: "key_left",
	KEY_RIGHT: "key_right",
}
const KEY_NAMES: Dictionary[int, String] = {
	KEY_SPACE: "INPUT_SPACE",
	KEY_ESCAPE: "Esc",
	KEY_UP: "INPUT_ARROW_UP",
	KEY_DOWN: "INPUT_ARROW_DOWN",
	KEY_LEFT: "INPUT_ARROW_LEFT",
	KEY_RIGHT: "INPUT_ARROW_RIGHT",
	KEY_META: "INPUT_META",
	KEY_CAPSLOCK: "INPUT_CAPS_LOCK",
	KEY_PAGEUP: "INPUT_PAGE_UP",
	KEY_PAGEDOWN: "INPUT_PAGE_DOWN",
}
const MOUSE_NAMES: Dictionary[int, String] = {
	MOUSE_BUTTON_LEFT: "INPUT_MOUSE_LEFT",
	MOUSE_BUTTON_RIGHT: "INPUT_MOUSE_RIGHT",
	MOUSE_BUTTON_MIDDLE: "INPUT_MIDDLE",
	MOUSE_BUTTON_XBUTTON1: "INPUT_MOUSE_BACK",
	MOUSE_BUTTON_XBUTTON2: "INPUT_MOUSE_FORWARD",
}

var action: StringName
## Mostra esta entrada em vez da atual: a escolhida e ainda não gravada.
var preview: String = ""
## Nome do ícone em uso; vazio quando a tecla é escrita por extenso.
var icon: String = ""
## Letra desenhada sobre `key_blank`.
var letter: String = ""
## Nome (ou chave de tradução) da tecla sem ícone.
var caption: String = ""

var _side: float
## Nulo segue o último aparelho; verdadeiro ou falso fixa controle ou teclado.
var _pad: Variant


func _init(game_action: StringName, side: float = UiKit.ICON_LARGE, pad: Variant = null) -> void:
	super("", side)
	action = game_action
	_side = side
	_pad = pad


func _ready() -> void:
	super()
	LastDevice.changed.connect(refresh.unbind(1))
	Options.current.changed.connect(refresh)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED:
		if is_node_ready():
			refresh()


## Ícone da entrada (`key:N`, `mouse:N`, `button:N`), ou vazio se não há um.
static func icon_for(code: String, kind: InputDevice.Kind) -> String:
	var value: int = code.get_slice(":", 1).to_int()
	if code.begins_with("key:"):
		return KEY_ICONS.get(value, "")
	if code.begins_with("mouse:"):
		return "mouse_middle" if value == MOUSE_BUTTON_MIDDLE else ""
	if DPAD.has(value):
		return DPAD[value]
	var at: int = PAD_BUTTONS.find(value)
	return "" if at < 0 else PADS.get(kind, PADS[InputDevice.Kind.XBOX])[at]


## Nome da entrada: texto pronto ou chave de tradução.
static func name_for(code: String) -> String:
	var value: int = code.get_slice(":", 1).to_int()
	if code.begins_with("mouse:"):
		return MOUSE_NAMES.get(value, "")
	if code.begins_with("button:"):
		if value == JOY_BUTTON_LEFT_STICK:
			return "L3"
		return "R3" if value == JOY_BUTTON_RIGHT_STICK else "#%d" % value
	if KEY_NAMES.has(value):
		return KEY_NAMES[value]
	# O código guarda a posição da tecla: o que se mostra é a letra do layout.
	var label: int = value
	if DisplayServer.get_name() != "headless":
		label = DisplayServer.keyboard_get_label_from_physical(value as Key)
	return OS.get_keycode_string((label if label else value) as Key)


static func start_name(kind: InputDevice.Kind) -> String:
	return START_NAMES.get(kind, "Start")


func refresh() -> void:
	var kind: InputDevice.Kind = LastDevice.last_used
	var pad: bool = kind != InputDevice.Kind.KEYBOARD if _pad == null else _pad
	if pad:
		kind = LastDevice.last_pad
	var codes: PackedStringArray = [preview] if preview != "" else Controls.codes_of(action, pad)
	letter = ""
	caption = ""
	if codes.is_empty():
		# Só o andar no controle não tem botão: é o analógico.
		icon = "pad_stick"
	else:
		icon = icon_for(codes[0], kind)
		if icon == "":
			var shown: String = name_for(codes[0])
			if not pad and codes[0].begins_with("key:") and shown.length() == 1:
				icon = "key_blank"
				letter = shown
			else:
				caption = shown
	texture = null if icon == "" else load("res://assets/ui/icons/%s.png" % icon)
	var width: float = _side
	if caption != "":
		var box: StyleBox = get_theme_stylebox(&"panel", &"KeyCap")
		var text_size: Vector2 = get_theme_default_font().get_string_size(
			tr(caption), HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_default_font_size()
		)
		width = maxf(_side, text_size.x + box.get_minimum_size().x)
	custom_minimum_size = Vector2(width, _side)
	queue_redraw()


func _draw() -> void:
	super()
	var font: Font = get_theme_default_font()
	var color: Color = get_theme_color(&"foreground", &"Tokens")
	var font_size: int = get_theme_default_font_size()
	var text: String = letter
	if caption != "":
		draw_style_box(get_theme_stylebox(&"panel", &"KeyCap"), Rect2(Vector2.ZERO, size))
		text = tr(caption)
	elif letter != "":
		# A letra acompanha o ícone desenhado, que só cresce em passos inteiros.
		var ratio: float = get_global_transform_with_canvas().get_scale().x
		font_size = roundi(PIXELS * factor_for(_side, ratio) / ratio * 0.55)
	if text == "":
		return
	var height: float = font.get_ascent(font_size) - font.get_descent(font_size)
	var at: Vector2 = Vector2(0.0, (size.y + height) / 2.0)
	if caption == "":
		# A face de `key_blank` fica um pixel da arte acima do meio do ícone.
		var zoom: float = get_global_transform_with_canvas().get_scale().x
		at.y -= factor_for(_side, zoom) / zoom
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
