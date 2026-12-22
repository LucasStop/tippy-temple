extends Node

## Robô do E2E: entra no templo, um deles traz uma relíquia pequena (100 de ouro)
## e os dois esperam na ponte. Joga só pelas ações do `InputMap`.
##
## Ainda NÃO há E2E de partida. O PR 10b precisa:
## 1. `main.gd` aceitar `--host`, `--join=`, `--port=` e `--players=N` com
##    `net/session.gd`, e encerrar o `NetworkTime` em `ended`.
## 2. Em um argumento de teste, adicionar este nó depois de criar a arena, com
##    `arena`, `me` (o id local) e `fetch` em um único lado.
## 3. Ligar `InterpolationServer.set_server_enabled(true)`, desligado sem janela,
##    ANTES de criar a arena: desligado, ele ignora o registro dos objetos.
## 4. Chamar `jump_meter.gd`.sample a cada quadro, num nó com `process_priority`
##    alto, para medir depois da interpolação.
## 5. Cada lado imprimir resultado e ouro (PR 9) e os saltos; `two_players.sh`
##    compara os dois, com `udp_proxy.py` no meio e um tempo limite.

## Ponto logo dentro da porta e ponto de espera na ponte.
const DOOR: Vector2 = Vector2(8.5, 0)
const BRIDGE: Vector2 = Vector2(12.5, 0)
const TAP_SECONDS: float = 0.15
## Maior que a ida e volta: tocar de novo antes de saber que pegou soltaria.
const RETRY_SECONDS: float = 1.0

var arena: Arena
var me: int
var fetch: bool = false

## O que o robô quer neste quadro, em coordenadas do disco.
var move: Vector2 = Vector2.ZERO
var act: bool = false

var _entered: bool = false
var _tapping: float = 0.0


func _process(delta: float) -> void:
	think(delta)
	press(arena.player_with(me).input.view_yaw)


func think(delta: float) -> void:
	move = Vector2.ZERO
	_tapping = maxf(0.0, _tapping - delta)
	act = _tapping > RETRY_SECONDS
	var player: Player = arena.player_with(me)
	var place: Walker.Place = player.place()
	if place == Walker.Place.FALLEN:
		return
	var at: Vector2 = Vector2(player.pos.x, player.pos.z)
	_entered = _entered or (place == Walker.Place.DISC and at.distance_to(DOOR) < 1.0)
	var relic: Item = _relic() if fetch else null
	if relic != null and relic.holder != me:
		var spot: Vector2 = Vector2(relic.pos.x, relic.pos.z)
		if place == Walker.Place.BRIDGE:
			_go(at, DOOR)
		elif at.distance_to(spot) > arena.balance.reach * 0.7:
			_go(at, spot)
		elif _tapping == 0.0:
			_tapping = RETRY_SECONDS + TAP_SECONDS
			act = true
	elif relic == null and not _entered:
		_go(at, DOOR)
	else:
		# Só sai do disco alinhado com a porta, senão cai.
		var aligned: bool = at.x > DOOR.x - 0.3 and absf(at.y) < 0.5
		_go(at, BRIDGE if place == Walker.Place.BRIDGE or aligned else DOOR)


## Traduz a vontade em ações. `view_yaw` desfaz o giro que `PlayerInput` aplica.
func press(view_yaw: float) -> void:
	var on_screen: Vector2 = move.rotated(view_yaw)
	_axis(&"left", &"right", on_screen.x)
	_axis(&"up", &"down", on_screen.y)
	if act != Input.is_action_pressed(&"act"):
		if act:
			Input.action_press(&"act")
		else:
			Input.action_release(&"act")


func _axis(negative: StringName, positive: StringName, value: float) -> void:
	for side: Array in [[negative, -value], [positive, value]]:
		if side[1] > 0.0:
			Input.action_press(side[0], side[1])
		else:
			Input.action_release(side[0])


func _go(from: Vector2, to: Vector2) -> void:
	if from.distance_to(to) > 0.2:
		move = from.direction_to(to)


## A relíquia pequena que ainda dá para buscar, ou a que já está comigo. Nenhuma
## depois de uma entrega.
func _relic() -> Item:
	var found: Item = null
	for item: Item in arena.items:
		if item.cargo.kind != Balance.Kind.SMALL:
			continue
		if item.state == Cargo.State.DELIVERED:
			return null
		if found == null and item.state in [Cargo.State.LOOSE, Cargo.State.HELD]:
			found = item
	return found
