class_name Item
extends Node3D

## Relíquia ou estátua na cena. O estado só muda no anfitrião.

const MODELS: Dictionary[Balance.Kind, PackedScene] = {
	Balance.Kind.SMALL: preload("res://assets/models/vaso.glb"),
	Balance.Kind.LARGE: preload("res://assets/models/mascara.glb"),
	Balance.Kind.STATUE: preload("res://assets/models/estatua.glb"),
	Balance.Kind.MEDIUM: preload("res://assets/models/coroa.glb"),
}
## Nas mãos, a relíquia encolhe, desce e vai à frente do pivô `hold`, para não
## cobrir o rosto de quem olha para a câmera. O número é a escala.
const IN_HANDS: Dictionary[Balance.Kind, Vector4] = {
	Balance.Kind.SMALL: Vector4(0, -0.55, -0.2, 0.8),
	Balance.Kind.LARGE: Vector4(0, -0.55, -0.2, 0.8),
	Balance.Kind.MEDIUM: Vector4(0, -0.45, -0.25, 0.85),
}
const SPARKLE_EVERY: float = 0.6

var cargo: Cargo
var arena: Arena
## Distância entre a estátua e quem a agarrou, só no anfitrião.
var grip: Vector3

## Estado enviado pela rede.
var holder: int = 0
var pos: Vector3:
	get:
		return cargo.pos
	set(value):
		cargo.pos = value
var state: Cargo.State:
	get:
		return cargo.state
	set(value):
		cargo.state = value

var _model: Node3D
var _seen: Cargo.State = Cargo.State.LOOSE
var _sparkle_in: float = SPARKLE_EVERY


func _init(in_arena: Arena, kind: Balance.Kind, at: Vector3) -> void:
	arena = in_arena
	cargo = Cargo.new(kind, at)
	_model = Models.spawn(self, MODELS[kind])


func grab(player: Player) -> void:
	state = Cargo.State.HELD
	holder = player.id
	grip = pos - player.pos


func let_go() -> void:
	cargo.release()
	holder = 0


## Relíquia carregada é desenhada nas mãos de quem carrega, para não ficar para
## trás quando a rede atrasa. Entrega e brilho saem do estado replicado.
func _process(delta: float) -> void:
	visible = state in [Cargo.State.LOOSE, Cargo.State.HELD]
	var carrier: Player = arena.player_with(holder)
	if carrier != null and not cargo.is_statue():
		var fit: Vector4 = IN_HANDS[cargo.kind]
		var small: Basis = Basis.from_scale(Vector3.ONE * fit.w)
		global_transform = (
			carrier.avatar.hold.global_transform * Transform3D(small, Vector3(fit.x, fit.y, fit.z))
		)
		_model.rotation.y = 0.0
	else:
		transform = arena.frame(pos)
		# A frente dos modelos é -Z; no chão, ela olha para a câmera inicial.
		_model.rotation.y = PI
	if state != _seen:
		_seen = state
		if state == Cargo.State.DELIVERED:
			Fx.burst(arena, Fx.Kind.DELIVER, arena.frame(pos).origin + Vector3.UP)
	if cargo.kind == Balance.Kind.LARGE and visible:
		_sparkle(delta)


func _sparkle(delta: float) -> void:
	_sparkle_in -= delta
	if _sparkle_in > 0.0:
		return
	_sparkle_in = SPARKLE_EVERY
	var spot: Vector3 = Vector3(randf_range(-0.45, 0.45), randf_range(0.4, 1.1), -0.3)
	Fx.burst(arena, Fx.Kind.SPARKLE, transform * _model.transform * spot)
