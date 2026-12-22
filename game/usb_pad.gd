class_name UsbPad
extends Node

## Controle com fio do protocolo do Xbox 360 no Mac. O macOS não o mostra à Godot;
## a extensão em native/xpad lê o USB, e aqui os bytes viram eventos comuns de controle.

## Fora da faixa que a Godot dá aos controles que ela mesma enxerga.
const DEVICE: int = 100
const REPORT_SIZE: int = 20
## Só existe no Mac: citar o nome como tipo quebraria o jogo nos outros sistemas.
const READER: StringName = &"XpadReader"
const BUTTONS: Dictionary[int, JoyButton] = {
	0x0001: JOY_BUTTON_DPAD_UP,
	0x0002: JOY_BUTTON_DPAD_DOWN,
	0x0004: JOY_BUTTON_DPAD_LEFT,
	0x0008: JOY_BUTTON_DPAD_RIGHT,
	0x0010: JOY_BUTTON_START,
	0x0020: JOY_BUTTON_BACK,
	0x0040: JOY_BUTTON_LEFT_STICK,
	0x0080: JOY_BUTTON_RIGHT_STICK,
	0x0100: JOY_BUTTON_LEFT_SHOULDER,
	0x0200: JOY_BUTTON_RIGHT_SHOULDER,
	0x0400: JOY_BUTTON_GUIDE,
	0x1000: JOY_BUTTON_A,
	0x2000: JOY_BUTTON_B,
	0x4000: JOY_BUTTON_X,
	0x8000: JOY_BUTTON_Y,
}

var _reader: Object
var _pressed: int = 0
var _axes: Dictionary[JoyAxis, float] = {}


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or not ClassDB.class_exists(READER):
		set_process(false)
		return
	_reader = ClassDB.instantiate(READER)
	_reader.call(&"start")


func _exit_tree() -> void:
	apply(PackedByteArray())
	if _reader:
		_reader.call(&"stop")
		_reader.free()
		_reader = null


func _process(_delta: float) -> void:
	# Janela sem foco solta tudo, senão o personagem continua andando sozinho.
	var focused: bool = get_window().has_focus()
	apply(_reader.call(&"poll") if focused else PackedByteArray())


## Envia só o que mudou. Relatório vazio (controle desligado) solta tudo.
func apply(report: PackedByteArray) -> void:
	if report.size() < REPORT_SIZE:
		report = PackedByteArray()
		report.resize(REPORT_SIZE)
	var pressed: int = report.decode_u16(2)
	for mask: int in BUTTONS:
		if (pressed ^ _pressed) & mask:
			_send_button(BUTTONS[mask], pressed & mask != 0)
	_pressed = pressed
	_send_axis(JOY_AXIS_TRIGGER_LEFT, report[4] / 255.0)
	_send_axis(JOY_AXIS_TRIGGER_RIGHT, report[5] / 255.0)
	_send_axis(JOY_AXIS_LEFT_X, _stick(report, 6))
	_send_axis(JOY_AXIS_LEFT_Y, -_stick(report, 8))
	_send_axis(JOY_AXIS_RIGHT_X, _stick(report, 10))
	_send_axis(JOY_AXIS_RIGHT_Y, -_stick(report, 12))


func _stick(report: PackedByteArray, at: int) -> float:
	return maxf(report.decode_s16(at) / 32767.0, -1.0)


func _send_button(button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = DEVICE
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _send_axis(axis: JoyAxis, value: float) -> void:
	if is_equal_approx(value, _axes.get(axis, 0.0)):
		return
	_axes[axis] = value
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = DEVICE
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
