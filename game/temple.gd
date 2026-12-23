class_name Temple
extends Node3D

## O cenário do templo: disco, pino, porta, ponte, nível de bolha e fundo. Só
## desenha o que o `Arena` diz; as medidas das regras vêm de `Balance`.

const SLICE: PackedScene = preload("res://assets/models/fatia_disco.glb")
const PINS: Array[PackedScene] = [
	preload("res://assets/models/pino_0.glb"),
	preload("res://assets/models/pino_1.glb"),
	preload("res://assets/models/pino_2.glb"),
	preload("res://assets/models/pino_3.glb"),
]
const DOOR: PackedScene = preload("res://assets/models/porta.glb")
const PLANK: PackedScene = preload("res://assets/models/ponte_tabua.glb")
const RAIL: PackedScene = preload("res://assets/models/corrimao.glb")
const LEVEL: PackedScene = preload("res://assets/models/nivel_bolha.glb")
const COLUMN: PackedScene = preload("res://assets/models/coluna.glb")
const BACKDROP: Shader = preload("res://game/shaders/backdrop.gdshader")

## Folga de cada lado além de `door_half_width`, que é onde fica o centro de quem
## passa: sobra o braço e o chapéu até a face do poste.
const CLEARANCE: float = 0.65
## Meia largura do vão e largura da tábua e da viga nos modelos.
const DOOR_MODEL_HALF: float = 1.5
const PLANK_MODEL_WIDTH: float = 3.6
const BEAM_MODEL_WIDTH: float = 4.6
const PIN_AT: float = -33.1
## Altura, no mundo, das rachaduras que a câmera alcança.
const CRACK_AT: float = -8.0
const DUST_EVERY: float = 0.25
## Ângulo em graus, distância do centro e altura do topo de cada coluna. O topo
## baixo deixa a da frente sempre abaixo do disco, em qualquer giro da câmera.
const COLUMNS: Array[Vector3] = [
	Vector3(15, 22, 3),
	Vector3(78, 27, 0),
	Vector3(140, 21, 4),
	Vector3(205, 25, 1),
	Vector3(262, 23, -2),
	Vector3(322, 28, 3),
]
const BUBBLE_TRAVEL: float = 0.45

var stage: int = 0
var danger: Danger.Level = Danger.Level.SAFE

var _arena: Arena
var _disc: Node3D = Node3D.new()
var _planks: Array[Node3D] = []
## Pedaços de corrimão sobre o trecho que liga o chão girado ao fixo: x, x e lado.
var _ramp_rails: Array[Node3D] = []
var _ramp_spans: Array[Vector3] = []
var _pins: Array[Node3D] = []
var _bubble: Node3D
var _bubble_rest: Vector3
var _dust_in: float = 0.0


func _init(arena: Arena) -> void:
	_arena = arena
	name = "Temple"
	_add_backdrop()
	_add_disc()
	_add_pin()
	_add_bridge()
	_add_door()
	_add_columns()
	stage = arena.balance.pin_stage_at(arena.elapsed)
	_show_stage()


func _ready() -> void:
	Fx.warm_up(self)
	_process(0.0)


func _process(delta: float) -> void:
	var tilt: Vector2 = _arena.tilt
	var balance: Balance = _arena.balance
	_disc.basis = Tilt.basis_of(tilt)
	var wide: float = _plank_scale()
	for index: int in _planks.size():
		var x: float = _plank_x(index)
		# Na rampa a tábua estica até encostar na vizinha, senão vira escada.
		var ramp: bool = x < balance.disc_radius + balance.ramp_length
		var model: float = 0.4 if ramp and tilt != Vector2.ZERO else 0.5
		_lay(_planks[index], Vector3(x - 0.25, x + 0.25, 0), model, wide)
	for index: int in _ramp_rails.size():
		_lay(_ramp_rails[index], _ramp_spans[index], 2.0, 1.0)
	# A bolha sobe para o lado alto.
	var lean: Vector2 = tilt / balance.limit_at(_arena.elapsed)
	var off: Vector2 = -lean.limit_length(1.0) * BUBBLE_TRAVEL
	_bubble.position = _bubble_rest + Vector3(off.x, 0, off.y)
	_dust(delta)
	var now: int = balance.pin_stage_at(_arena.elapsed)
	if now != stage:
		if now > stage:
			Fx.burst(self, Fx.Kind.CRACK, Vector3(0, CRACK_AT, 0))
		stage = now
		_show_stage()


## Com o templo em perigo, cai pó do alto do pino.
func _dust(delta: float) -> void:
	var over: bool = _arena.result != MatchRules.Result.NONE
	var lean: float = 0.0 if over else _arena.tilt.length()
	danger = Danger.next(danger, lean, _arena.elapsed, _arena.balance)
	_dust_in = maxf(0.0, _dust_in - delta)
	if danger == Danger.Level.SAFE or _dust_in > 0.0:
		return
	_dust_in = DUST_EVERY
	var side: Vector2 = Vector2.RIGHT.rotated(randf() * TAU) * randf_range(1.0, 5.0)
	Fx.burst(self, Fx.Kind.DUST, Vector3(side.x, -1.2, side.y))


func _show_stage() -> void:
	for index: int in _pins.size():
		_pins[index].visible = index == stage


func _add_backdrop() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(2, 2)
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = BACKDROP
	paint.set_shader_parameter("sky", Color("#6CB7D4"))
	paint.set_shader_parameter("haze", Color("#C4E3E4"))
	paint.set_shader_parameter("deep", Color("#5E97AE"))
	var back: MeshInstance3D = MeshInstance3D.new()
	back.mesh = quad
	back.material_override = paint
	back.extra_cull_margin = 16000.0
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(back)


func _add_disc() -> void:
	add_child(_disc)
	for index: int in 8:
		Models.spawn(_disc, SLICE).rotation.y = TAU * index / 8.0
	var level: Node3D = Models.spawn(_disc, LEVEL)
	# Quase todo afundado no chão, para não engolir os pés de quem passa.
	level.position.y = -0.06
	_bubble = level.find_child("bubble", true, false)
	_bubble_rest = _bubble.position


func _add_pin() -> void:
	for scene: PackedScene in PINS:
		var pin: Node3D = Models.spawn(self, scene)
		pin.position.y = PIN_AT
		_pins.append(pin)


func _plank_x(index: int) -> float:
	return _arena.balance.disc_radius + 0.25 + index * 0.5


func _plank_scale() -> float:
	return (_arena.balance.door_half_width + CLEARANCE) * 2.0 / PLANK_MODEL_WIDTH


func _add_bridge() -> void:
	var balance: Balance = _arena.balance
	for index: int in roundi((balance.bridge_end - balance.disc_radius) / 0.5):
		_planks.append(Models.spawn(self, PLANK))
	var side_at: float = balance.door_half_width + CLEARANCE + 0.05
	var fixed_from: float = balance.disc_radius + balance.ramp_length
	for side: float in [-side_at, side_at]:
		var x: float = balance.disc_radius
		while x < fixed_from - 0.01:
			var rail: Node3D = Models.spawn(self, RAIL)
			_ramp_rails.append(rail)
			_ramp_spans.append(Vector3(x, minf(x + 1.0, fixed_from), side))
			x += 1.0
		x = fixed_from
		while x < balance.bridge_end - 0.01:
			var length: float = minf(2.0, balance.bridge_end - x)
			var rail: Node3D = Models.spawn(self, RAIL)
			rail.position = Vector3(x + length / 2.0, 0, side)
			rail.scale.x = length / 2.0
			x += length


## Deita a peça, que mede `model` em X, sobre o trecho da ponte: x de ida, x de
## volta e o afastamento do meio. No trecho que liga os dois chãos ela inclina
## junto, sem degraus.
func _lay(piece: Node3D, span: Vector3, model: float, wide: float) -> void:
	var from: Transform3D = _arena.frame(Vector3(span.x, 0, 0))
	var to: Transform3D = _arena.frame(Vector3(span.y, 0, 0))
	var start: Vector3 = from.origin + from.basis.z * span.z
	var end: Vector3 = to.origin + to.basis.z * span.z
	var along: Vector3 = end - start
	var across: Vector3 = from.basis.z.slerp(to.basis.z, 0.5)
	var up: Vector3 = across.cross(along).normalized()
	piece.transform = Transform3D(
		Basis(along / model, up, along.cross(up).normalized() * wide), (start + end) / 2.0
	)


func _add_door() -> void:
	var balance: Balance = _arena.balance
	var door: Node3D = Models.spawn(self, DOOR)
	door.position.x = balance.disc_radius + balance.ramp_length
	var shift: float = balance.door_half_width + CLEARANCE - DOOR_MODEL_HALF
	for side: Array in [
		["batente_n", -shift], ["sapata_n", -shift], ["batente_s", shift], ["sapata_s", shift]
	]:
		(door.find_child(side[0], true, false) as Node3D).position.z += side[1]
	var beam: Node3D = door.find_child("viga", true, false)
	beam.scale.z = (BEAM_MODEL_WIDTH + shift * 2.0) / BEAM_MODEL_WIDTH


func _add_columns() -> void:
	for spot: Vector3 in COLUMNS:
		var column: Node3D = Models.spawn(self, COLUMN)
		var at: Vector2 = Vector2.from_angle(deg_to_rad(spot.x)) * spot.y
		column.position = Vector3(at.x, spot.z - 64.0, at.y)
		for mesh: MeshInstance3D in column.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(mesh.material_override as ShaderMaterial).set_shader_parameter("haze", 0.75)
