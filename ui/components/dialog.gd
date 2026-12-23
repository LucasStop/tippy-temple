class_name UiDialog
extends Control

## Diálogo de confirmação ou erro sobre a tela. O primeiro botão recebe o foco;
## Esc ou B só fecham, a menos que `on_back` diga outra coisa.

var ui: Interface
var on_back: Callable
var title: UiLabel
var body: UiLabel

var _actions: HFlowContainer


func _init(
	title_key: String, body_key: String, args: Array = [], kind: Notice.Kind = Notice.Kind.ERROR
) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var scrim: Panel = Panel.new()
	scrim.theme_type_variation = &"Scrim"
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)
	var inside: VBoxContainer = UiKit.panel(self, UiKit.DIALOG_WIDTH, &"DialogPanel")
	var head: HBoxContainer = HBoxContainer.new()
	inside.add_child(head)
	head.add_child(PixelIcon.new(Notice.ICONS[kind], UiKit.ICON_LARGE))
	title = UiLabel.new(title_key, [], &"HeadingLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	body = UiLabel.new(body_key, args)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	inside.add_child(body)
	_actions = HFlowContainer.new()
	inside.add_child(_actions)
	if kind == Notice.Kind.ERROR:
		ready.connect(UiSound.ring.bind(&"error"))


## O botão fecha o diálogo e depois faz `action`.
func add_action(key: String, action: Callable = Callable(), variation: StringName = &"") -> Button:
	var press: Callable = func() -> void:
		ui.close_dialog()
		if action.is_valid():
			action.call()
	var made: Button = UiKit.button(key, press, variation)
	_actions.add_child(made)
	return made


func main_focus() -> Control:
	return _actions.get_child(0) if _actions.get_child_count() > 0 else null


func back() -> void:
	ui.close_dialog()
	if on_back.is_valid():
		on_back.call()
