class_name Controls
extends RefCounted

## Teclas e botões da seção 5 do GDD: padrão, troca e conflito. A troca vale
## no `InputMap`; uma entrada é descrita em texto: `key:N`, `mouse:N`, `button:N`.

## Qualquer controle: o número que o sistema dá a cada um varia.
const ANY_GAMEPAD: int = -1
const KEYS: Dictionary[StringName, Array] = {
	&"left": [KEY_A],
	&"right": [KEY_D],
	&"up": [KEY_W],
	&"down": [KEY_S],
	&"jump": [KEY_SPACE],
	&"crouch": [KEY_CTRL],
	&"act": [KEY_E],
	&"turn_left": [KEY_Q],
	&"turn_right": [KEY_R],
	&"point": [KEY_F],
	&"pause": [KEY_ESCAPE],
}
const MOUSE: Dictionary[StringName, MouseButton] = {&"point": MOUSE_BUTTON_MIDDLE}
## A roda fica de fora porque não dá para segurar.
const MOUSE_BINDABLE: Array[int] = [
	MOUSE_BUTTON_LEFT,
	MOUSE_BUTTON_RIGHT,
	MOUSE_BUTTON_MIDDLE,
	MOUSE_BUTTON_XBUTTON1,
	MOUSE_BUTTON_XBUTTON2,
]
const BUTTONS: Dictionary[StringName, JoyButton] = {
	&"jump": JOY_BUTTON_A,
	&"crouch": JOY_BUTTON_B,
	&"act": JOY_BUTTON_X,
	&"turn_left": JOY_BUTTON_LEFT_SHOULDER,
	&"turn_right": JOY_BUTTON_RIGHT_SHOULDER,
	&"point": JOY_BUTTON_DPAD_UP,
	&"pause": JOY_BUTTON_START,
}
const STICK: Dictionary[StringName, Array] = {
	&"left": [JOY_AXIS_LEFT_X, -1.0],
	&"right": [JOY_AXIS_LEFT_X, 1.0],
	&"up": [JOY_AXIS_LEFT_Y, -1.0],
	&"down": [JOY_AXIS_LEFT_Y, 1.0],
}


static func register() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for code: String in default_codes(action, false) + default_codes(action, true):
			InputMap.action_add_event(action, event_of(code))
		if STICK.has(action):
			var stick: InputEventJoypadMotion = InputEventJoypadMotion.new()
			stick.device = ANY_GAMEPAD
			stick.axis = STICK[action][0]
			stick.axis_value = STICK[action][1]
			InputMap.action_add_event(action, stick)


## Volta ao padrão, no teclado e no controle. Quem estiver com uma entrada
## padrão desta ação volta ao padrão também, naquele lado.
static func reset(action: StringName) -> void:
	register()
	_restore(action, false)
	_restore(action, true)


## Termina porque os padrões não se repetem entre ações.
static func _restore(action: StringName, pad: bool) -> void:
	var codes: PackedStringArray = default_codes(action, pad)
	assign(action, pad, codes)
	for code: String in codes:
		var other: StringName = conflict(action, event_of(code))
		if other != &"":
			_restore(other, pad)


static func default_codes(action: StringName, pad: bool) -> PackedStringArray:
	var codes: PackedStringArray = []
	if pad:
		if BUTTONS.has(action):
			codes.append("button:%d" % BUTTONS[action])
		return codes
	for key: Key in KEYS[action]:
		codes.append("key:%d" % key)
	if MOUSE.has(action):
		codes.append("mouse:%d" % MOUSE[action])
	return codes


## O que está valendo agora: teclado e mouse, ou botões do controle.
static func codes_of(action: StringName, pad: bool) -> PackedStringArray:
	register()
	var codes: PackedStringArray = []
	for event: InputEvent in InputMap.action_get_events(action):
		var code: String = code_of(event)
		if code != "" and code.begins_with("button:") == pad:
			codes.append(code)
	return codes


## Troca as entradas de um lado sem tocar no outro nem no analógico.
static func assign(action: StringName, pad: bool, codes: PackedStringArray) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		var code: String = code_of(event)
		if code != "" and code.begins_with("button:") == pad:
			InputMap.action_erase_event(action, event)
	for code: String in codes:
		# A mesma entrada duas vezes sobraria numa troca, que só tira uma.
		if not codes_of(action, pad).has(code):
			InputMap.action_add_event(action, event_of(code))


## Outra ação do jogo que já usa essa entrada, ou `&""`.
static func conflict(action: StringName, event: InputEvent) -> StringName:
	var code: String = code_of(event)
	for other: StringName in KEYS:
		if other != action and codes_of(other, code.begins_with("button:")).has(code):
			return other
	return &""


## Passa a ação para a tecla ou o botão apertado. Com conflito, nada muda e a
## outra ação é devolvida; com `swap`, ela fica com o que esta tinha, e se isso a
## deixasse sem nada a troca é recusada. Evento que não serve de tecla nem de
## botão é ignorado.
static func rebind(action: StringName, event: InputEvent, swap: bool = false) -> StringName:
	var code: String = code_of(event)
	if code == "" or event_of(code) == null:
		return &""
	var pad: bool = code.begins_with("button:")
	var other: StringName = conflict(action, event)
	if other != &"":
		var rest: PackedStringArray = codes_of(other, pad)
		rest.remove_at(rest.find(code))
		if rest.is_empty():
			rest = codes_of(action, pad)
		if not swap or rest.is_empty():
			return other
		assign(other, pad, rest)
	assign(action, pad, [code])
	return &""


## Só a tecla física e o botão: modificadores e número do controle ficam de fora.
static func code_of(event: InputEvent) -> String:
	if event is InputEventKey:
		var key: InputEventKey = event
		var code: Key = key.physical_keycode if key.physical_keycode else key.keycode
		return "key:%d" % code if code else ""
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event
		return "mouse:%d" % mouse.button_index if mouse.button_index in MOUSE_BINDABLE else ""
	if event is InputEventJoypadButton:
		return "button:%d" % (event as InputEventJoypadButton).button_index
	return ""


## Nulo quando o texto não descreve uma entrada que exista.
static func event_of(code: String) -> InputEvent:
	var number: String = code.get_slice(":", 1)
	# O tamanho barra o que estoura 64 bits, e a volta a texto o que não é número.
	var value: int = number.to_int() if number.length() <= 10 else -1
	if value < 0 or str(value) != number:
		return null
	var event: InputEvent = null
	match code.trim_suffix(number):
		"key:":
			if _is_key(value):
				event = InputEventKey.new()
				event.set("physical_keycode", value)
		"mouse:":
			if value in MOUSE_BINDABLE:
				event = InputEventMouseButton.new()
				event.set("button_index", value)
				event.device = ANY_GAMEPAD
		"button:":
			if value < JOY_BUTTON_MAX:
				event = InputEventJoypadButton.new()
				event.set("button_index", value)
				event.device = ANY_GAMEPAD
	return event


## Tecla que a engine conhece: o nome dela leva de volta ao mesmo número.
static func _is_key(value: int) -> bool:
	# A máscara barra modificadores somados à tecla.
	if value < KEY_SPACE or value == KEY_UNKNOWN or value & KEY_CODE_MASK != value:
		return false
	return OS.find_keycode_from_string(OS.get_keycode_string(value)) == value
