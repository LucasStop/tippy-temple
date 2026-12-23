class_name UiKit
extends RefCounted

## Peças pequenas que toda tela usa. Cor, fonte e espaço vêm do tema; o que o tema
## não guarda (larguras e tamanhos) está aqui.

const PANEL_WIDTH: float = 640.0
const FORM_WIDTH: float = 960.0
const WIDE_WIDTH: float = 1560.0
const DIALOG_WIDTH: float = 900.0
const LOGO_SIZE: Vector2 = Vector2(440, 286)
const SLIDER_WIDTH: float = 420.0
const PERCENT_WIDTH: float = 110.0
const KEY_WIDTH: float = 260.0
const KEY_HEIGHT: float = 58.0
const ICON: float = 32.0
const ICON_LARGE: float = 48.0
## Botões que desfazem ou voltam.
const BACK_KEYS: Array[String] = ["COMMON_BACK", "COMMON_CANCEL", "HUD_RESUME", "HUD_STAY"]


static func button(key: String, action: Callable, variation: StringName = &"") -> Button:
	var made: Button = Button.new()
	made.text = key
	made.theme_type_variation = variation
	var sound: StringName = &"back" if key in BACK_KEYS else &"confirm"
	# Antes da ação, que pode fechar a tela.
	made.pressed.connect(UiSound.ring.bind(sound))
	made.pressed.connect(action)
	return made


## Campo de texto que escreve assim que ganha o foco e não o prende: a Godot só
## entra em edição com Enter vindo das setas, e em edição engole cima, baixo e Esc.
static func text_field() -> LineEdit:
	var made: LineEdit = LineEdit.new()
	made.focus_entered.connect(_start_typing.bind(made), CONNECT_DEFERRED)
	made.gui_input.connect(_field_input.bind(made))
	return made


static func _start_typing(field: LineEdit) -> void:
	# O foco pode já ter saído até a chamada adiada chegar.
	if not field.has_focus():
		return
	field.edit()
	# Sem isto, quem chega num campo preenchido escreve antes do texto. Com o
	# mouse, o cursor fica onde a pessoa clicou.
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		field.caret_column = field.text.length()


static func _field_input(event: InputEvent, field: LineEdit) -> void:
	# Fora da edição o campo deixa o Esc ou B passar, e um toque só já volta.
	if event.is_action_pressed(&"ui_cancel"):
		field.unedit()
	for move: Array in [[&"ui_up", SIDE_TOP], [&"ui_down", SIDE_BOTTOM]]:
		# O analógico manda vários eventos num empurrão só; vale o primeiro.
		if event is InputEventJoypadMotion and not Input.is_action_just_pressed(move[0]):
			continue
		if event.is_action_pressed(move[0], true):
			var next: Control = field.find_valid_focus_neighbor(move[1])
			if next != null:
				next.grab_focus()
			field.accept_event()


static func column(variation: StringName = &"Column") -> VBoxContainer:
	var made: VBoxContainer = VBoxContainer.new()
	made.theme_type_variation = variation
	return made


static func row() -> HFlowContainer:
	var made: HFlowContainer = HFlowContainer.new()
	made.alignment = FlowContainer.ALIGNMENT_CENTER
	return made


## Painel centrado na área segura, dentro de `parent`. Devolve a coluna de dentro.
static func panel(parent: Control, width: float, variation: StringName = &"") -> VBoxContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.theme_type_variation = &"ScreenMargin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(margin)
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(center)
	var box: PanelContainer = PanelContainer.new()
	box.theme_type_variation = variation
	box.custom_minimum_size.x = width
	center.add_child(box)
	var inside: VBoxContainer = column()
	box.add_child(inside)
	return inside
