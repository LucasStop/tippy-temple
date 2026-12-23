class_name LicenseScreen
extends UiScreen

## Primeira abertura: o acordo da Epic só deixa entregar o SDK a quem aceita a
## licença do jogo (docs/adr/0001-stack.md). Os mesmos textos vão no pacote.

## Subir quando o texto mudar: o jogo pergunta de novo.
const VERSION: String = "1"
const TEXTS: Dictionary[String, String] = {
	"pt": "res://ui/legal/license_pt.txt", "en": "res://ui/legal/license_en.txt"
}
const WIDTH: float = 1400.0
const TEXT_HEIGHT: float = 620.0
## Pontos por segundo com a direção segurada.
const SCROLL_SPEED: float = 900.0

var accept_button: Button
var scroll: ScrollContainer = ScrollContainer.new()

var _scrolled: float = 0.0


func build() -> void:
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	inside.add_child(UiLabel.new("LICENSE_TITLE", [], &"HeadingLabel"))
	scroll.custom_minimum_size.y = TEXT_HEIGHT
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inside.add_child(scroll)
	var language: String = "pt" if TranslationServer.get_locale().begins_with("pt") else "en"
	var text: Label = Label.new()
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.text = FileAccess.get_file_as_string(TEXTS[language])
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(text)
	var actions: HFlowContainer = UiKit.row()
	inside.add_child(actions)
	accept_button = UiKit.button("LICENSE_ACCEPT", _accept, &"PrimaryButton")
	actions.add_child(accept_button)
	actions.add_child(UiKit.button("MENU_QUIT", get_tree().quit))


func main_focus() -> Control:
	return accept_button


## Os botões ficam lado a lado: cima e baixo sobram para o texto.
func _process(delta: float) -> void:
	var push: float = Input.get_axis(&"ui_up", &"ui_down")
	if push == 0.0:
		_scrolled = scroll.scroll_vertical
		return
	var bar: ScrollBar = scroll.get_v_scroll_bar()
	var last: float = bar.max_value - bar.page
	_scrolled = clampf(_scrolled + push * SCROLL_SPEED * delta, 0.0, last)
	scroll.scroll_vertical = roundi(_scrolled)


func _accept() -> void:
	Options.current.license = VERSION
	Options.current.save()
	ui.go(&"menu")
