class_name UiSound
extends AudioStreamPlayer

## Os sons da interface. A `Interface` cria um; sem ela, `play` não faz nada.

const DIR: String = "res://assets/audio/sfx/ui_%s.wav"
const MOVES: Array[StringName] = [
	&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"
]

static var _current: UiSound

## O último som, para os testes.
var last: StringName = &""


func _init() -> void:
	bus = &"Sfx"
	stream = AudioStreamPolyphonic.new()
	max_polyphony = 1


func _ready() -> void:
	_current = self
	super.play()
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func _exit_tree() -> void:
	get_viewport().gui_focus_changed.disconnect(_on_focus_changed)
	if _current == self:
		_current = null


## `move`, `confirm`, `back`, `error` ou `ready`.
static func ring(sound: StringName) -> void:
	if _current == null:
		return
	_current.last = sound
	var voices: AudioStreamPlaybackPolyphonic = _current.get_stream_playback()
	if voices != null:
		voices.play_stream(load(DIR % sound))


## Só quando a pessoa move o foco: ao abrir uma tela, ele chega sozinho.
func _on_focus_changed(_control: Control) -> void:
	for action: StringName in MOVES:
		if Input.is_action_pressed(action):
			ring(&"move")
			return
