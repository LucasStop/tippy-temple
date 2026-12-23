class_name UiScreen
extends Control

## Base de uma tela. A `Interface` preenche `ui` e `data`, põe na árvore e chama
## `build`. Uma tela por arquivo, em `ui/screens/`.

var ui: Interface
var data: Dictionary = {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func build() -> void:
	pass


## Onde o foco começa.
func main_focus() -> Control:
	return null


## Esc ou B. Verdadeiro se a tela usou o evento.
func back() -> bool:
	return false


## A sala acabou ou não abriu. Verdadeiro se a própria tela mostra o erro; senão a
## `Interface` volta ao menu com o diálogo.
func handle_end(_failure: EosRoom.Failure, _reason: Session.Reason) -> bool:
	return false
