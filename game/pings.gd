class_name Pings
extends Node

## Lugares apontados (US-16). Filho de `Main` com nome fixo, para a rede o achar.
## Quem aponta pede ao anfitrião, que confere e repassa a quem joga. Cada jogador
## tem um lugar por vez, em coordenadas do disco: ele acompanha a inclinação.

signal pinged(id: int)

## Uma por personagem, na ordem de entrada; as mesmas do símbolo de cada um.
const COLORS: Array[Color] = [
	Color("#1C4A27"), Color("#2C1A44"), Color("#7A2E22"), Color("#1B5796")
]
const RING_LIFT: float = 0.06

## Guardadas, como em `Fx`: soltas, o shader seria recompilado no meio da partida.
static var _shapes: Dictionary[Color, TorusMesh] = {}

## Quem apontou e onde.
var spots: Dictionary[int, Vector3] = {}

var _main: Main
var _left: Dictionary[int, float] = {}
var _rings: Dictionary[int, MeshInstance3D] = {}
## Só no anfitrião: quando cada um pode apontar de novo, em milissegundos.
var _next_at: Dictionary[int, int] = {}


func _init(main: Main) -> void:
	name = "Pings"
	_main = main
	main.round_started.connect(clear.unbind(1))
	main.leaving.connect(clear)


func clear() -> void:
	for id: int in spots.keys():
		_remove(id)
	_next_at.clear()


func _unhandled_input(event: InputEvent) -> void:
	if PlayerInput.blocked or _main.arena == null or not event.is_action_pressed(&"point"):
		return
	var me: Player = _main.arena.player_with(multiplayer.get_unique_id())
	if me == null:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadButton:
		# Sem mouse, aponta à frente de quem joga.
		var facing: float = me.avatar.rotation.y
		var ahead: Vector3 = Vector3(-sin(facing), 0, -cos(facing))
		point(on_floor(me.pos + ahead * _main.arena.balance.ping_distance, _main.arena.balance))
	else:
		point(_main.view.floor_at(get_viewport().get_mouse_position(), _main.arena))


## O ponto no chão, ou o mais perto dele na borda do disco.
static func on_floor(at: Vector3, balance: Balance) -> Vector3:
	at.y = 0.0
	if Walker.place_at(at, balance) != Walker.Place.FALLEN:
		return at
	return at.normalized() * (balance.disc_radius - 0.5)


func point(at: Vector3) -> void:
	if multiplayer.is_server():
		_accept(1, at)
	else:
		_ask.rpc_id(1, at)


@rpc("any_peer", "reliable")
func _ask(at: Vector3) -> void:
	if multiplayer.is_server():
		_accept(multiplayer.get_remote_sender_id(), at)


## O pedido vem da rede: só vale de quem joga, num ponto que existe e sem pressa.
func _accept(id: int, at: Vector3) -> void:
	var arena: Arena = _main.arena
	if arena == null or arena.result != MatchRules.Result.NONE or not at.is_finite():
		return
	if not _plays(id):
		return
	at.y = 0.0
	var now: int = Time.get_ticks_msec()
	if Walker.place_at(at, arena.balance) == Walker.Place.FALLEN or now < _next_at.get(id, 0):
		return
	_next_at[id] = now + int(arena.balance.ping_every * 1000.0)
	for player: Player in arena.players:
		if player.id in multiplayer.get_peers():
			_show.rpc_id(player.id, id, at)
	_show(id, at)


@rpc("authority", "reliable")
func _show(id: int, at: Vector3) -> void:
	# A rodada pode ter acabado no caminho, ou quem apontou ter saído.
	if not _plays(id):
		return
	_remove(id)
	spots[id] = at
	_left[id] = _main.arena.balance.ping_seconds
	_rings[id] = _ring(COLORS[_main.arena.player_with(id).look])
	_main.arena.add_child(_rings[id])
	_place(id)
	pinged.emit(id)


func _process(delta: float) -> void:
	for id: int in spots.keys():
		_left[id] -= delta
		if _left[id] <= 0.0 or not _plays(id):
			_remove(id)
		else:
			_place(id)


func _plays(id: int) -> bool:
	return _main.arena != null and _main.arena.players.has(_main.arena.player_with(id))


func _place(id: int) -> void:
	var at: Transform3D = _main.arena.frame(spots[id])
	_rings[id].transform = at.translated_local(Vector3.UP * RING_LIFT)


func _remove(id: int) -> void:
	# O anel vive no templo e some com ele.
	if _rings.has(id) and is_instance_valid(_rings[id]):
		_rings[id].queue_free()
	_rings.erase(id)
	spots.erase(id)
	_left.erase(id)


static func _ring(color: Color) -> MeshInstance3D:
	if not _shapes.has(color):
		var shape: TorusMesh = TorusMesh.new()
		shape.inner_radius = 0.55
		shape.outer_radius = 0.8
		shape.rings = 24
		shape.ring_segments = 4
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = color
		shape.material = paint
		_shapes[color] = shape
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = _shapes[color]
	ring.scale.y = 0.3
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring
