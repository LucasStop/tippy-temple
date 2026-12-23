class_name MenuScreen
extends UiScreen

## T01: menu principal, com o ouro guardado.

const LOGOS: Dictionary[String, String] = {
	"pt": "res://assets/ui/logo_pt.png", "en": "res://assets/ui/logo_en.png"
}

var create_button: Button
var gold: UiLabel

var _logo: TextureRect = TextureRect.new()


func build() -> void:
	var inside: VBoxContainer = UiKit.panel(self, UiKit.PANEL_WIDTH)
	_logo.custom_minimum_size = UiKit.LOGO_SIZE
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	inside.add_child(_logo)
	_show_logo()
	create_button = UiKit.button("MENU_CREATE", ui.go.bind(&"create"), &"PrimaryButton")
	inside.add_child(create_button)
	inside.add_child(UiKit.button("MENU_JOIN_WITH_CODE", ui.go.bind(&"join")))
	inside.add_child(UiKit.button("MENU_OPEN_OPTIONS", ui.go.bind(&"options")))
	inside.add_child(UiKit.button("MENU_QUIT", _quit))
	var saved: int = ui.saved_gold()
	var key: String = "MENU_SAVED_GOLD" if saved > 0 else "MENU_NO_GOLD"
	gold = UiLabel.new(key, [saved], &"MutedLabel")
	inside.add_child(gold)


func main_focus() -> Control:
	return create_button


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _logo.is_inside_tree():
		_show_logo()


## O arquivo não traz mipmaps, e reduzido sem eles o contorno serrilha.
func _show_logo() -> void:
	var language: String = "pt" if TranslationServer.get_locale().begins_with("pt") else "en"
	var image: Image = (load(LOGOS[language]) as Texture2D).get_image()
	image.generate_mipmaps()
	_logo.texture = ImageTexture.create_from_image(image)


func _quit() -> void:
	get_tree().quit()
