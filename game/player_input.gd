class_name PlayerInput
extends Node

## Comandos de um jogador. Pertence a quem joga; o resto do jogador é do
## anfitrião.

## Com um menu, um diálogo ou um campo aberto por cima da partida: o personagem
## para e a câmera não gira.
static var blocked: bool = false

var move: Vector2 = Vector2.ZERO
var jump: bool = false
var crouch: bool = false
## Pegar, soltar e, segurando, empurrar.
var act: bool = false
## Um toque pega a estátua e outro a larga. Vai junto do comando porque só o
## anfitrião sabe, na hora do toque, o que o jogador carrega.
var toggle_push: bool = false

## Giro da câmera em radianos: "para cima" é sempre para cima na tela.
var view_yaw: float = 0.0

var _jump_pressed: bool = false
var _act_pressed: bool = false
var _crouch_latched: bool = false
## O botão que fechou o menu, ou começou a partida, ainda está apertado e não pode
## virar pulo.
var _holding_over: bool = false


func _ready() -> void:
	set_process(is_multiplayer_authority())
	_holding_over = blocked or _is_pressing()
	if is_multiplayer_authority():
		NetworkTime.before_tick_loop.connect(gather)


## Guarda o toque até o próximo passo da rede, que é mais lento que a tela.
func _process(_delta: float) -> void:
	if blocked or _holding_over:
		_holding_over = blocked or _is_pressing()
		_jump_pressed = false
		_act_pressed = false
		return
	_jump_pressed = _jump_pressed or Input.is_action_just_pressed(&"jump")
	_act_pressed = _act_pressed or Input.is_action_just_pressed(&"act")
	if Input.is_action_just_pressed(&"crouch"):
		_crouch_latched = not _crouch_latched


## Agachado por alternância continua agachado; o resto para.
func gather() -> void:
	if blocked or _holding_over:
		move = Vector2.ZERO
		jump = false
		act = false
		crouch = Options.current.toggle_crouch and _crouch_latched
		return
	move = to_disc(Input.get_vector(&"left", &"right", &"up", &"down"), view_yaw)
	jump = _jump_pressed
	if Options.current.toggle_crouch:
		crouch = _crouch_latched
	else:
		crouch = Input.is_action_pressed(&"crouch")
		_crouch_latched = false
	act = _act_pressed or Input.is_action_pressed(&"act")
	toggle_push = Options.current.toggle_push
	_jump_pressed = false
	_act_pressed = false


func _is_pressing() -> bool:
	return (
		Input.is_action_pressed(&"jump")
		or Input.is_action_pressed(&"act")
		or Input.is_action_pressed(&"crouch")
	)


static func to_disc(on_screen: Vector2, yaw: float) -> Vector2:
	return on_screen.rotated(-yaw)
