class_name Player
extends Node3D

## Um jogador na cena: junta as regras de `Walker`, os comandos e o netfox.
## O estado só muda em `simulate`; o resto é desenho.

const COLORS: Array[Color] = [
	Color("#2C6A3A"), Color("#2C1A44"), Color("#7A2E22"), Color("#1B5796")
]

var walker: Walker = Walker.new()
var input: PlayerInput = PlayerInput.new()
var arena: Arena
var id: int
## Personagem: 0 cartógrafa, 1 mergulhador, 2 cozinheira, 3 carteiro.
var look: int
## Toques de pegar e soltar que o templo ainda não atendeu: true é apertar.
var acts: Array[bool] = []

## Estado enviado pela rede, guardado no `walker`.
var pos: Vector3:
	get:
		return walker.pos
	set(value):
		walker.pos = value
var fall_speed: float:
	get:
		return walker.fall_speed
	set(value):
		walker.fall_speed = value
var fallen_for: float:
	get:
		return walker.fallen_for
	set(value):
		walker.fallen_for = value

var _body: Node3D = Node3D.new()
var _yaw: float = 0.0
var _drawn: Vector3
var _acting: bool = false
var _was_below: bool = false
var _smooth: TickInterpolator = TickInterpolator.new()


func _init(in_arena: Arena, peer: int, order: int, in_look: int) -> void:
	arena = in_arena
	id = peer
	look = posmod(in_look, COLORS.size())
	name = str(id)
	pos = Vector3(13.0 + floorf(order / 2.0), 0, 0.8 if order % 2 == 0 else -0.8)
	_drawn = pos
	input.name = "Input"
	input.set_multiplayer_authority(id)
	add_child(input)
	add_child(_body)
	var color: Color = COLORS[look]
	Blocks.add(_body, Vector3(0.7, 1.0, 0.5), Vector3(0, 0.5, 0), color, true)
	Blocks.add(_body, Vector3(0.75, 0.75, 0.75), Vector3(0, 1.375, 0), Color("#E9A978"), true)
	Blocks.add(_body, Vector3(0.5, 0.12, 0.1), Vector3(0, 1.45, -0.4), Color("#140F18"), true)
	_add_netfox()


func _add_netfox() -> void:
	var sync: RollbackSynchronizer = RollbackSynchronizer.new()
	sync.root = self
	arena.only_for_players(sync.visibility_filter)
	sync.state_properties = [":pos", ":fall_speed", ":fallen_for"]
	sync.input_properties = [
		"Input:move", "Input:jump", "Input:crouch", "Input:act", "Input:toggle_push"
	]
	add_child(sync)
	_smooth.root = self
	_smooth.properties = [":pos"]
	add_child(_smooth)


func _ready() -> void:
	NetworkTime.after_tick_loop.connect(skip_smoothing_on_respawn)


## Sem isso, quem volta seria desenhado subindo do abismo até a ponte.
func skip_smoothing_on_respawn() -> void:
	if _was_below and pos.y >= 0.0:
		_smooth.teleport()
	_was_below = pos.y < 0.0


func _rollback_tick(delta: float, _tick: int, is_fresh: bool) -> void:
	simulate(delta)
	if is_fresh and is_multiplayer_authority():
		note_act()


func simulate(delta: float) -> void:
	walker.move = input.move
	walker.jump = input.jump
	walker.crouch = input.crouch
	walker.load_kind = arena.load_of(id)
	walker.step(delta, arena.tilt, arena.slip(), arena.balance)


## Fora de `simulate` porque a rede repete passos e cada toque vale uma vez.
func note_act() -> void:
	if input.act != _acting:
		_acting = input.act
		acts.append(_acting)


func place() -> Walker.Place:
	return walker.place(arena.balance)


func _process(_delta: float) -> void:
	var walked: Vector2 = Vector2(pos.x - _drawn.x, pos.z - _drawn.z)
	if walked.length() > 0.01:
		_yaw = atan2(-walked.x, -walked.y)
		_drawn = pos
	transform = arena.frame(pos)
	_body.rotation.y = _yaw
	_body.scale.y = 0.6 if input.crouch else 1.0
