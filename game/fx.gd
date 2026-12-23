class_name Fx
extends CPUParticles3D

## Efeitos de partículas, um disparo por vez. Só desenho.

enum Kind { LAND, SLIDE, SPARKLE, CRACK, DELIVER, DUST }

## Cor, quantidade, velocidade, gravidade, duração e lado do grão em metros.
const LOOKS: Dictionary[Kind, Array] = {
	Kind.LAND: [Color("#F1E2BE"), 10, 2.2, -4.0, 0.4, 0.16],
	Kind.SLIDE: [Color("#F1E2BE"), 4, 1.0, -2.0, 0.35, 0.14],
	Kind.SPARKLE: [Color("#FFF9C8"), 2, 0.4, 0.0, 0.5, 0.12],
	Kind.CRACK: [Color("#A6BCAE"), 24, 2.5, -9.0, 0.9, 0.22],
	Kind.DUST: [Color("#F1E2BE"), 6, 1.2, -3.0, 0.8, 0.2],
	Kind.DELIVER: [Color("#FFD81A"), 30, 4.5, -8.0, 0.9, 0.18],
}

## Guardados: sem ninguém segurando o material, a Godot solta o shader e o
## recompila no meio da partida.
static var _paints: Dictionary[Kind, StandardMaterial3D] = {}


## `size` encolhe o disparo que só aquece o shader, e que sai mesmo com pouco
## movimento. Nulo quando o efeito fica desligado.
static func burst(parent: Node3D, kind: Kind, at: Vector3, size: float = 1.0) -> Fx:
	var calm: bool = Options.current.reduce_motion and size == 1.0
	# Com pouco movimento, só a entrega continua, e menor: é aviso, não enfeite.
	if calm and kind != Kind.DELIVER:
		return null
	var look: Array = LOOKS[kind]
	var fx: Fx = Fx.new()
	fx.position = at
	fx.one_shot = true
	fx.explosiveness = 1.0
	fx.amount = maxi(1, int(look[1]) / (3 if calm else 1))
	fx.lifetime = look[4]
	fx.direction = Vector3.UP
	fx.spread = 75.0
	fx.initial_velocity_max = float(look[2]) * (0.3 if calm else 1.0)
	fx.initial_velocity_min = fx.initial_velocity_max * 0.4
	fx.gravity = Vector3(0, look[3], 0)
	var grain: BoxMesh = BoxMesh.new()
	grain.size = Vector3.ONE * float(look[5]) * size
	grain.material = _paint(kind)
	fx.mesh = grain
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.finished.connect(fx.queue_free)
	parent.add_child(fx)
	fx.emitting = true
	return fx


## Um disparo minúsculo de cada efeito, para o templo novo já compilar tudo.
static func warm_up(parent: Node3D) -> void:
	for kind: Kind in LOOKS:
		burst(parent, kind, Vector3(0, 0.3, 0), 0.02)


## Transparente fica fora da profundidade, e o grão não ganha contorno.
static func _paint(kind: Kind) -> StandardMaterial3D:
	if not _paints.has(kind):
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = LOOKS[kind][0]
		paint.albedo_color.a = 0.95
		_paints[kind] = paint
	return _paints[kind]
