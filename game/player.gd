class_name Player
extends Node3D

## Um jogador na cena: junta as regras de `Walker`, os comandos e o netfox.
## O estado só muda em `simulate`; o resto é desenho.

var walker: Walker = Walker.new()
var input: PlayerInput = PlayerInput.new()
var arena: Arena
var id: int
## Personagem: 0 cartógrafa, 1 mergulhador, 2 cozinheira, 3 carteiro.
var look: int
## Toques de pegar e soltar que o templo ainda não atendeu: true é apertar.
var acts: Array[bool] = []
var avatar: Avatar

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
## Vai no estado porque os comandos de um convidado não chegam aos outros.
var crouching: bool:
	get:
		return walker.crouch
	set(value):
		walker.crouch = value

var _acting: bool = false
var _was_below: bool = false
var _smooth: TickInterpolator = TickInterpolator.new()


func _init(in_arena: Arena, peer: int, order: int, in_look: int) -> void:
	arena = in_arena
	id = peer
	look = posmod(in_look, Avatar.MODELS.size())
	name = str(id)
	pos = Vector3(13.0 + floorf(order / 2.0), 0, 0.8 if order % 2 == 0 else -0.8)
	input.name = "Input"
	input.set_multiplayer_authority(id)
	add_child(input)
	avatar = Avatar.new(self, look)
	add_child(avatar)
	_add_netfox()


func _add_netfox() -> void:
	var sync: RollbackSynchronizer = RollbackSynchronizer.new()
	sync.root = self
	arena.only_for_players(sync.visibility_filter)
	sync.state_properties = [":pos", ":fall_speed", ":fallen_for", ":crouching"]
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
	transform = arena.frame(pos)
