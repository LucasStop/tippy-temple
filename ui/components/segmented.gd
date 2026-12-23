class_name Segmented
extends HFlowContainer

## Escolha de um entre poucos. Os rótulos são chaves de tradução ou texto que não
## muda com o idioma ("2", "Português").

signal chosen(value: Variant)

var value: Variant

var _values: Array = []


## `items` é uma lista de pares `[valor, rótulo]`.
func _init(items: Array, current: Variant) -> void:
	value = current
	var group: ButtonGroup = ButtonGroup.new()
	for item: Array in items:
		var option: Button = UiKit.button(item[1], _choose.bind(item[0]), &"SegmentButton")
		option.toggle_mode = true
		option.button_group = group
		option.set_pressed_no_signal(item[0] == current)
		_values.append(item[0])
		add_child(option)


## O botão escolhido, para começar o foco nele.
func selected() -> Button:
	var at: int = _values.find(value)
	return get_child(maxi(at, 0)) as Button


func _choose(picked: Variant) -> void:
	if picked != value:
		value = picked
		chosen.emit(picked)
