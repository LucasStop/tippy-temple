class_name Avatar
extends Node3D

## O boneco de um jogador e a animação dele. Lê só o que todos os lados têm (o
## estado replicado e a própria previsão) e nunca o altera. Os comandos dos
## outros não chegam ao convidado: andar, escorregar e cair saem da posição.

const MODELS: Array[PackedScene] = [
	preload("res://assets/models/cartografa.glb"),
	preload("res://assets/models/mergulhador.glb"),
	preload("res://assets/models/cozinheira.glb"),
	preload("res://assets/models/carteiro.glb"),
]
const BLEND: float = 0.1
## Metros por segundo abaixo dos quais o boneco está parado.
const WALKING: float = 0.5
## Entre dois passos da rede a posição pode repetir; não é parar.
const STOP_AFTER: float = 0.1
## Altura até onde o boneco está no chão: entre dois passos da rede a posição é
## interpolada e pode não passar pelo zero.
const FLOOR: float = 0.01
## Metros num quadro que só acontecem na volta à ponte.
const JUMP_CUT: float = 1.0
const DUST_EVERY: float = 0.15

## Pivô onde vai a relíquia.
var hold: Node3D
## Animação escolhida.
var clip: StringName = &""

var _player: Player
var _animation: AnimationPlayer
var _last: Vector3
var _still_for: float = STOP_AFTER
var _yaw: float = PI / 2.0
var _paused: bool = false
var _airborne: bool = false
var _relic: Item
var _one_shot: StringName = &""
var _dust_in: float = 0.0


func _init(player: Player, look: int) -> void:
	_player = player
	_last = player.pos
	var model: Node3D = Models.spawn(self, MODELS[look], Models.PEOPLE_LIGHT)
	hold = model.find_child("hold", true, false)
	_animation = model.find_children("*", "AnimationPlayer", true, false)[0]
	_animation.animation_finished.connect(_on_finished)
	rotation.y = _yaw


func _ready() -> void:
	_relic = _held_relic()
	_process(0.0)


func _process(delta: float) -> void:
	var at: Vector3 = _player.pos
	var step: Vector2 = Vector2(at.x - _last.x, at.z - _last.z)
	_last = at
	var walked: bool = step.length() > WALKING * delta and step.length() < JUMP_CUT
	_still_for = 0.0 if walked else _still_for + delta
	var moving: bool = _still_for < STOP_AFTER
	var fallen: bool = _player.place() == Walker.Place.FALLEN
	_watch_load(fallen)
	_watch_floor(at, fallen)
	if moving:
		_one_shot = &""
	var arena: Arena = _player.arena
	var held: Item = arena.held_by(_player.id)
	var sliding: bool = (
		moving
		and _player.place() == Walker.Place.DISC
		and at.y <= FLOOR
		and arena.tilt.length() > arena.slip()
	)
	_turn(step, held, moving)
	var next: StringName = &"idle"
	var paused: bool = false
	if arena.result == MatchRules.Result.VICTORY:
		next = &"cheer"
	elif fallen:
		next = &"fall"
	elif at.y > FLOOR:
		next = &"jump"
	elif _one_shot != &"":
		next = _one_shot
	elif held != null and held.cargo.is_statue():
		next = &"push"
		paused = not moving
	elif sliding:
		next = &"slide"
		_raise_dust(delta)
	elif _player.crouching and not moving:
		next = &"crouch"
	elif held != null:
		next = &"carry"
		paused = not moving
	elif moving:
		next = &"walk"
	# Interrompida, a animação não avisa que acabou, e voltaria a tocar no pouso.
	if next != _one_shot:
		_one_shot = &""
	_play(next, paused)


func _held_relic() -> Item:
	var held: Item = _player.arena.held_by(_player.id)
	return held if held != null and not held.cargo.is_statue() else null


## Pegar e soltar saem da troca de quem segura. Entrega e queda não são soltar.
func _watch_load(fallen: bool) -> void:
	var now: Item = _held_relic()
	if now == _relic:
		return
	if now != null:
		_one_shot = &"pick"
	elif _relic.state == Cargo.State.LOOSE and not fallen:
		_one_shot = &"drop"
	_relic = now


## Poeira ao pousar. Voltar à ponte depois de cair não é pousar.
func _watch_floor(at: Vector3, fallen: bool) -> void:
	if at.y > 0.05:
		_airborne = true
	elif _airborne and at.y >= 0.0 and at.y <= FLOOR and not fallen:
		_airborne = false
		_dust(Fx.Kind.LAND)
	elif at.y < 0.0:
		_airborne = false


func _raise_dust(delta: float) -> void:
	_dust_in -= delta
	if _dust_in <= 0.0:
		_dust_in = DUST_EVERY
		_dust(Fx.Kind.SLIDE)


func _dust(kind: Fx.Kind) -> void:
	var arena: Arena = _player.arena
	Fx.burst(arena, kind, arena.frame(_player.pos).origin + Vector3.UP * 0.1)


## Empurrando, olha a estátua (puxar não vira de costas); comemorando, a câmera.
func _turn(step: Vector2, held: Item, moving: bool) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var toward: Vector2 = Vector2.ZERO
	if _player.arena.result == MatchRules.Result.VICTORY and camera != null:
		toward = Vector2(camera.global_basis.z.x, camera.global_basis.z.z)
	elif held != null and held.cargo.is_statue():
		toward = Vector2(held.pos.x - _player.pos.x, held.pos.z - _player.pos.z)
	elif moving and step.length() > 0.001 and step.length() < JUMP_CUT:
		toward = step
	if not toward.is_zero_approx():
		_yaw = atan2(-toward.x, -toward.y)
	rotation.y = _yaw


## Parado com carga ou com a estátua, a animação congela com as pernas juntas.
func _play(next: StringName, paused: bool) -> void:
	if next == clip and paused == _paused:
		return
	clip = next
	_paused = paused
	_animation.play(next, 0.0 if paused else BLEND)
	_animation.speed_scale = 0.0 if paused else 1.0
	if paused:
		_animation.seek(_animation.get_animation(next).length * 0.25, true)


func _on_finished(finished: StringName) -> void:
	if finished == _one_shot:
		_one_shot = &""
