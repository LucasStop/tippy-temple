class_name PingPin
extends Control

## O pino de um lugar apontado: cor e símbolo de quem apontou. A ponta fica na
## origem do nó.

const HEAD: float = 34.0
const TIP: float = 88.0

var _color: Color


func _init(look: int) -> void:
	_color = Pings.COLORS[look]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var symbol: PixelIcon = PixelIcon.new(PlayerCard.SYMBOLS[look], UiKit.ICON_LARGE)
	symbol.size = Vector2(UiKit.ICON_LARGE, UiKit.ICON_LARGE)
	symbol.position = Vector2(-UiKit.ICON_LARGE / 2.0, HEAD - TIP - UiKit.ICON_LARGE / 2.0)
	add_child(symbol)


func _draw() -> void:
	var head: Vector2 = Vector2(0, HEAD - TIP)
	var tail: PackedVector2Array = [
		Vector2(-22, head.y + 22), Vector2(22, head.y + 22), Vector2.ZERO
	]
	draw_colored_polygon(tail, _color)
	draw_circle(head, HEAD, _color)
	draw_circle(head, HEAD - 6.0, get_theme_color(&"surface", &"Tokens"))
