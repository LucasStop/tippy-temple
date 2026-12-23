class_name BubbleLevel
extends PanelContainer

## Nível de bolha (T03). A bolha sobe para o lado alto e a seta mostra o baixo,
## como aparecem na tela com a câmera no giro atual. Cada estado muda cor, ícone,
## palavra e borda.

const SIDE: float = 180.0
const RADIUS: float = 84.0
const TRAVEL: float = 56.0
const BORDER: Color = Color("#8A5A3A")
const INK: Color = Color("#140F18")
## Graus abaixo dos quais não há lado baixo para mostrar.
const FLAT: float = 0.5
const STATES: Dictionary[Danger.Level, Array] = {
	Danger.Level.SAFE: ["HUD_SAFE", "ok", &"success"],
	Danger.Level.SLIPPING: ["HUD_SLIPPING", "warning", &"warning"],
	Danger.Level.TIPPING: ["HUD_TIPPING", "error", &"danger"],
}

var state: Danger.Level = Danger.Level.SAFE
## Para onde o templo desce na tela, de 0 a 1 do limite.
var lean: Vector2 = Vector2.ZERO
var title: UiLabel = UiLabel.new("", [], &"HeadingLabel")

var _dial: Control = Control.new()
var _icon: PixelIcon = PixelIcon.new("ok", 36.0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = 320.0
	var inside: VBoxContainer = UiKit.column(&"TightColumn")
	add_child(inside)
	_dial.custom_minimum_size = Vector2(SIDE, SIDE)
	_dial.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial.draw.connect(_draw_dial)
	inside.add_child(_dial)
	var line: HBoxContainer = HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_child(line)
	line.add_child(_icon)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(title)
	var low_side: UiLabel = UiLabel.new("HUD_LOW_SIDE", [], &"CaptionLabel")
	# Com quebra de linha, o painel nasce estreito e guarda a altura daquela hora.
	low_side.autowrap_mode = TextServer.AUTOWRAP_OFF
	inside.add_child(low_side)
	_show_state()


## `tilt` em graus, no plano do disco; `yaw` é o giro da câmera.
func show_tilt(tilt: Vector2, limit: float, yaw: float, now: Danger.Level) -> void:
	lean = (tilt / limit).limit_length(1.0).rotated(yaw)
	if tilt.length() < FLAT:
		lean = Vector2.ZERO
	if now != state:
		state = now
		_show_state()
	_dial.queue_redraw()


func _show_state() -> void:
	title.show_text(STATES[state][0])
	_icon.texture = load("res://assets/ui/icons/%s.png" % STATES[state][1])


func _draw_dial() -> void:
	var center: Vector2 = _dial.size / 2.0
	var color: Color = get_theme_color(STATES[state][2], &"Tokens")
	_dial.draw_circle(center, RADIUS, Color.WHITE)
	if state == Danger.Level.TIPPING:
		for dash: int in 12:
			var from: float = dash * TAU / 12.0
			_dial.draw_arc(center, RADIUS, from, from + TAU / 17.0, 8, color, 12.0, true)
	else:
		var width: float = 6.0 if state == Danger.Level.SAFE else 12.0
		_dial.draw_arc(center, RADIUS, 0.0, TAU, 64, color, width, true)
	_dial.draw_arc(center, 28.0, 0.0, TAU, 32, BORDER, 3.0, true)
	var bubble: Vector2 = center - lean * TRAVEL
	_dial.draw_circle(bubble, 20.0, color)
	_dial.draw_arc(bubble, 20.0, 0.0, TAU, 32, INK, 3.0, true)
	if lean.is_zero_approx():
		return
	var arrow: PackedVector2Array = [
		Vector2(14, -10),
		Vector2(32, -10),
		Vector2(32, -22),
		Vector2(56, 0),
		Vector2(32, 22),
		Vector2(32, 10),
		Vector2(14, 10),
	]
	var turned: Transform2D = Transform2D(lean.angle(), center + lean.normalized() * 14.0)
	_dial.draw_colored_polygon(turned * arrow, INK)
