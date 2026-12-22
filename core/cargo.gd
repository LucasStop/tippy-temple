class_name Cargo
extends RefCounted

## Relíquia ou estátua. Só o anfitrião simula.

enum State { LOOSE, HELD, DELIVERED, LOST }

var kind: Balance.Kind
var pos: Vector3
var state: State = State.LOOSE


func _init(new_kind: Balance.Kind, start: Vector3) -> void:
	kind = new_kind
	pos = start


func is_statue() -> bool:
	return kind == Balance.Kind.STATUE


## Peso que o próprio objeto faz no disco. Relíquia carregada pesa junto de quem
## a carrega, que está no mesmo lugar.
func weight(balance: Balance) -> float:
	return balance.weight_of(kind) if state in [State.LOOSE, State.HELD] else 0.0


func step(delta: float, tilt: Vector2, slip: float, balance: Balance) -> void:
	if state == State.LOOSE:
		var slide: Vector2 = balance.slide_velocity(tilt, slip) * delta
		pos = Walker.through_door(pos, pos + Vector3(slide.x, 0, slide.y), balance)
	settle(balance)


## Decide o que acontece com o objeto que saiu do disco.
func settle(balance: Balance) -> void:
	if state in [State.DELIVERED, State.LOST]:
		return
	match Walker.place_at(pos, balance):
		Walker.Place.BRIDGE:
			state = State.LOST if is_statue() else State.DELIVERED
		Walker.Place.FALLEN:
			state = State.LOST


## Relíquia vai com quem carrega; estátua mantém a distância de quando foi
## agarrada, então anda junto ao empurrar e ao puxar.
func follow(carrier: Vector3, grip: Vector3) -> void:
	pos = carrier
	if is_statue():
		pos = Vector3(carrier.x + grip.x, 0, carrier.z + grip.z)


## No chão, onde estiver.
func release() -> void:
	if state == State.HELD:
		state = State.LOOSE
		pos.y = 0.0


static func nearest(items: Array[Cargo], from: Vector3, balance: Balance) -> Cargo:
	var best: Cargo = null
	var best_distance: float = balance.reach
	for item: Cargo in items:
		var distance: float = item.pos.distance_to(from)
		if item.state == State.LOOSE and distance <= best_distance:
			best = item
			best_distance = distance
	return best
