class_name Notice
extends PanelContainer

## Aviso com ícone, borda e texto: nunca só cor.

enum Kind { INFO, WARNING, ERROR }

const ICONS: Dictionary[Kind, String] = {
	Kind.INFO: "info", Kind.WARNING: "warning", Kind.ERROR: "error"
}
const VARIATIONS: Dictionary[Kind, StringName] = {
	Kind.INFO: &"NoticeInfo", Kind.WARNING: &"NoticeWarning", Kind.ERROR: &"NoticeError"
}

var label: UiLabel


func _init(kind: Kind, key: String, args: Array = [], quiet: bool = false) -> void:
	theme_type_variation = VARIATIONS[kind]
	var line: HBoxContainer = HBoxContainer.new()
	add_child(line)
	line.add_child(PixelIcon.new(ICONS[kind]))
	label = UiLabel.new(key, args)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	if kind == Kind.ERROR and not quiet:
		ready.connect(UiSound.ring.bind(&"error"))
