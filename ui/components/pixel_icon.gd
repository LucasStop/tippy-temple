class_name PixelIcon
extends Control

## Ícone de 16 px ampliado por número inteiro em pixels da janela, mesmo com a
## interface escalada por uma fração.

const PIXELS: int = 16

var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()


func _init(icon: String = "", side: float = UiKit.ICON) -> void:
	if icon != "":
		texture = load("res://assets/ui/icons/%s.png" % icon)
	custom_minimum_size = Vector2(side, side)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	set_notify_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED or what == NOTIFICATION_RESIZED:
		queue_redraw()


static func factor_for(side: float, scale_factor: float) -> int:
	return maxi(1, roundi(side * scale_factor / PIXELS))


func _draw() -> void:
	if texture == null:
		return
	var screen: Transform2D = get_global_transform_with_canvas()
	var ratio: float = screen.get_scale().x
	var side: float = PIXELS * factor_for(custom_minimum_size.x, ratio) / ratio
	var corner: Vector2 = (size - Vector2(side, side)) / 2.0
	# Canto em pixel inteiro, senão o `nearest` engole uma coluna.
	var snapped: Vector2 = (screen * corner).round()
	draw_texture_rect(texture, Rect2(screen.affine_inverse() * snapped, Vector2(side, side)), false)
