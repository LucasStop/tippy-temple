class_name UiLabel
extends Label

## Texto traduzido com lacunas `{0}`. Trocar o idioma refaz a frase na hora.
## Chave vazia mostra o primeiro argumento como veio (apelido, código da sala).

var key: String
var args: Array


func _init(text_key: String = "", values: Array = [], variation: StringName = &"") -> void:
	key = text_key
	args = values
	theme_type_variation = variation
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refresh()


func show_text(text_key: String, values: Array = []) -> void:
	key = text_key
	args = values
	refresh()


func refresh() -> void:
	if key == "":
		text = "" if args.is_empty() else str(args[0])
	else:
		text = tr(key).format(args)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		refresh()
