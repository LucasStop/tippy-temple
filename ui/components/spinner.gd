class_name Spinner
extends Control

## Roda de espera. Fica parada com "reduzir movimento"; o texto ao lado continua.

const SIDE: float = 40.0
const WIDTH: float = 6.0
const TURNS_PER_SECOND: float = 1.0

var angle: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if Options.current.reduce_motion:
		return
	angle = fmod(angle + delta * TAU * TURNS_PER_SECOND, TAU)
	queue_redraw()


func _draw() -> void:
	var radius: float = (SIDE - WIDTH) / 2.0
	var track: Color = get_theme_color(&"disabled", &"Tokens")
	var head: Color = get_theme_color(&"primary", &"Tokens")
	draw_arc(size / 2.0, radius, 0.0, TAU, 32, track, WIDTH, true)
	draw_arc(size / 2.0, radius, angle - PI / 2.0, angle, 12, head, WIDTH, true)
