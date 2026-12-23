class_name InputDevice
extends Node

## Qual aparelho foi usado por último, para os ícones de botão (US-11). É o
## autoload `LastDevice`.

signal changed(kind: Kind)

enum Kind { KEYBOARD, XBOX, PLAYSTATION, SWITCH, GENERIC }

## Abaixo disso é o analógico em repouso, que treme sozinho.
const STICK_NOISE: float = 0.5
const VENDORS: Dictionary[int, Kind] = {
	0x045e: Kind.XBOX, 0x054c: Kind.PLAYSTATION, 0x057e: Kind.SWITCH
}
## Para quando o fabricante não vem. A ordem importa: "Xbox Pro Controller" é Xbox.
const NAMES: Dictionary[String, Kind] = {
	"xbox": Kind.XBOX,
	"xinput": Kind.XBOX,
	"x-box": Kind.XBOX,
	"playstation": Kind.PLAYSTATION,
	"dualshock": Kind.PLAYSTATION,
	"dualsense": Kind.PLAYSTATION,
	"ps3": Kind.PLAYSTATION,
	"ps4": Kind.PLAYSTATION,
	"ps5": Kind.PLAYSTATION,
	"nintendo": Kind.SWITCH,
	"switch": Kind.SWITCH,
	"joy-con": Kind.SWITCH,
	"pro controller": Kind.SWITCH,
}

var last_used: Kind = Kind.KEYBOARD:
	set(value):
		last_used = value
		if value != Kind.KEYBOARD:
			last_pad = value
## Para mostrar botões a quem acabou de tocar no teclado.
var last_pad: Kind = Kind.XBOX


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Só o apertar conta: soltar acontece sozinho, como quando a janela perde o foco.
## Movimento do mouse não troca os ícones.
func _input(event: InputEvent) -> void:
	var kind: Kind
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		kind = Kind.KEYBOARD
	elif event is InputEventJoypadButton and event.is_pressed():
		kind = _gamepad(event.device)
	elif event is InputEventJoypadMotion and absf(event.axis_value) >= STICK_NOISE:
		kind = _gamepad(event.device)
	else:
		return
	if kind != last_used:
		last_used = kind
		changed.emit(kind)


static func kind_of(device: int, vendor: int, joy_name: String) -> Kind:
	if device == UsbPad.DEVICE:
		return Kind.XBOX
	if VENDORS.has(vendor):
		return VENDORS[vendor]
	var lower: String = joy_name.to_lower()
	for part: String in NAMES:
		if lower.contains(part):
			return NAMES[part]
	return Kind.GENERIC


func _gamepad(device: int) -> Kind:
	# O `UsbPad` não é um controle que a engine conheça: perguntar por ele dá erro.
	if not device in Input.get_connected_joypads():
		return kind_of(device, 0, "")
	var vendor: int = str(Input.get_joy_info(device).get("vendor_id", 0)).to_int()
	return kind_of(device, vendor, Input.get_joy_name(device))
