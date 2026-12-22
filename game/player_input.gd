class_name PlayerInput
extends Node

## Comandos de um jogador. Pertence a quem joga; o resto do jogador é do
## anfitrião.

var move: Vector2 = Vector2.ZERO
var jump: bool = false
var crouch: bool = false
## Pegar, soltar e, segurando, empurrar.
var act: bool = false

## Giro da câmera em radianos: "para cima" é sempre para cima na tela.
var view_yaw: float = 0.0

var _jump_pressed: bool = false
var _act_pressed: bool = false


func _ready() -> void:
	set_process(is_multiplayer_authority())
	if is_multiplayer_authority():
		NetworkTime.before_tick_loop.connect(gather)


## Guarda o toque até o próximo passo da rede, que é mais lento que a tela.
func _process(_delta: float) -> void:
	_jump_pressed = _jump_pressed or Input.is_action_just_pressed(&"jump")
	_act_pressed = _act_pressed or Input.is_action_just_pressed(&"act")


func gather() -> void:
	move = to_disc(Input.get_vector(&"left", &"right", &"up", &"down"), view_yaw)
	jump = _jump_pressed
	crouch = Input.is_action_pressed(&"crouch")
	act = _act_pressed or Input.is_action_pressed(&"act")
	_jump_pressed = false
	_act_pressed = false


static func to_disc(on_screen: Vector2, yaw: float) -> Vector2:
	return on_screen.rotated(-yaw)
