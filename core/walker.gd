class_name Walker
extends RefCounted

## Movimento de um jogador em coordenadas do disco (x, z no chão; y acima dele).
## Função pura do estado e dos comandos, para a rede poder repetir um passo.

enum Place { DISC, BRIDGE, FALLEN }

const FALL_FLOOR: float = -30.0

var pos: Vector3
var fall_speed: float = 0.0
var fallen_for: float = 0.0

var move: Vector2 = Vector2.ZERO
var jump: bool = false
var crouch: bool = false
var load_kind: Balance.Kind = Balance.Kind.NONE


func _init(start: Vector3 = Vector3.ZERO) -> void:
	pos = start


static func place_at(at: Vector3, balance: Balance) -> Place:
	if at.y < 0.0:
		return Place.FALLEN
	if Vector2(at.x, at.z).length() <= balance.disc_radius:
		return Place.DISC
	if at.x > 0.0 and at.x <= balance.bridge_end and absf(at.z) <= balance.door_half_width:
		return Place.BRIDGE
	return Place.FALLEN


## Quem sai do disco pelo arco da porta entra na ponte, mesmo em diagonal: o
## corrimão segura o lado. Devolve o destino corrigido.
static func through_door(from: Vector3, to: Vector3, balance: Balance) -> Vector3:
	var half: float = balance.door_half_width
	var inside: bool = place_at(from, balance) == Place.DISC
	var outside: bool = Vector2(to.x, to.z).length() > balance.disc_radius
	if inside and outside and from.x > 0.0 and absf(from.z) <= half:
		to.z = clampf(to.z, -half, half)
	return to


func place(balance: Balance) -> Place:
	return place_at(pos, balance)


func step(delta: float, tilt: Vector2, slip: float, balance: Balance) -> void:
	var from: Place = place(balance)
	if from == Place.FALLEN:
		_fall(delta, balance)
		return
	var wish: Vector2 = move.limit_length(1.0) if move.is_finite() else Vector2.ZERO
	var velocity: Vector2 = wish * balance.speed_with(load_kind)
	var braced: bool = crouch and wish.is_zero_approx() and pos.y == 0.0
	if from == Place.DISC and not braced:
		velocity += balance.slide_velocity(tilt, slip)
	pos = through_door(pos, pos + Vector3(velocity.x, 0, velocity.y) * delta, balance)
	if from == Place.BRIDGE:
		_stay_on_bridge(balance)
	_jump_or_land(delta, balance)


## A ponte tem corrimão: só se sai dela pela porta.
func _stay_on_bridge(balance: Balance) -> void:
	pos.z = clampf(pos.z, -balance.door_half_width, balance.door_half_width)
	pos.x = minf(pos.x, balance.bridge_end)


func _jump_or_land(delta: float, balance: Balance) -> void:
	if place(balance) != Place.FALLEN and pos.y == 0.0:
		if not jump:
			fall_speed = 0.0
			return
		fall_speed = -sqrt(2.0 * balance.gravity * balance.jump_height)
	pos.y -= fall_speed * delta + 0.5 * balance.gravity * delta * delta
	fall_speed += balance.gravity * delta
	var over_floor: bool = place_at(Vector3(pos.x, 0, pos.z), balance) != Place.FALLEN
	if over_floor and pos.y <= 0.0:
		pos.y = 0.0
		fall_speed = 0.0


func _fall(delta: float, balance: Balance) -> void:
	fallen_for += delta
	pos.y = maxf(FALL_FLOOR, pos.y - fall_speed * delta)
	fall_speed += balance.gravity * delta
	if fallen_for >= balance.respawn_after:
		pos = Vector3((balance.disc_radius + balance.bridge_end) / 2.0, 0, 0)
		fall_speed = 0.0
		fallen_for = 0.0
