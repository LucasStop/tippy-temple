class_name Item
extends Node3D

## Relíquia ou estátua na cena. O estado só muda no anfitrião.

const SIZES: Dictionary[Balance.Kind, Vector3] = {
	Balance.Kind.SMALL: Vector3(0.6, 0.7, 0.6),
	Balance.Kind.LARGE: Vector3(1.0, 1.1, 0.5),
	Balance.Kind.STATUE: Vector3(1.0, 1.9, 1.0),
	Balance.Kind.MEDIUM: Vector3(0.9, 0.45, 0.9),
}
const COLORS: Dictionary[Balance.Kind, Color] = {
	Balance.Kind.SMALL: Color("#0E7C7B"),
	Balance.Kind.LARGE: Color("#FFD81A"),
	Balance.Kind.STATUE: Color("#56626B"),
	Balance.Kind.MEDIUM: Color("#8E3FA8"),
}
const OVER_HEAD: Vector3 = Vector3(0, 1.8, 0)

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


func _init(in_arena: Arena, kind: Balance.Kind, at: Vector3) -> void:
	arena = in_arena
	cargo = Cargo.new(kind, at)
	var size: Vector3 = SIZES[kind]
	Blocks.add(self, size, Vector3(0, size.y / 2.0, 0), COLORS[kind])


func grab(player: Player) -> void:
	state = Cargo.State.HELD
	holder = player.id
	grip = pos - player.pos


func let_go() -> void:
	cargo.release()
	holder = 0


## Relíquia carregada é desenhada na cabeça de quem carrega, para não ficar para
## trás quando a rede atrasa.
func _process(_delta: float) -> void:
	visible = state in [Cargo.State.LOOSE, Cargo.State.HELD]
	transform = arena.frame(pos)
	var carrier: Player = arena.player_with(holder)
	if carrier != null and not cargo.is_statue():
		transform = arena.frame(carrier.pos).translated_local(OVER_HEAD)
