class_name Balance
extends Resource

## Números do jogo, seção 4 do GDD. Único lugar onde eles existem.
## Ângulos em graus, distâncias em metros, tempo em segundos.

## Espécie nova entra no fim: o número trafega na rede e está no `layout`.
enum Kind { NONE, SMALL, LARGE, STATUE, MEDIUM }

@export_group("Templo")
@export var disc_radius: float = 10.0
## Dividida pelo número de jogadores do início da partida.
@export var stiffness: float = 1.6
@export var tilt_speed: float = 12.0
@export var max_tilt: float = 45.0
@export var limit_start: float = 25.0
@export var limit_min: float = 15.0
@export var limit_drop_every: float = 30.0
@export var slip_margin: float = 7.0
@export var flip_after: float = 1.5

@export_group("Ponte")
@export var door_half_width: float = 1.5
@export var bridge_end: float = 16.0
## Trecho da ponte que liga o chão girado ao fixo. Só muda o desenho.
@export var ramp_length: float = 2.0
@export var exit_after: float = 3.0
@export var restart_after: float = 5.0

@export_group("Jogador")
@export var player_weight: float = 1.0
@export var walk_speed: float = 5.0
@export var jump_height: float = 1.2
@export var gravity: float = 20.0
@export var respawn_after: float = 8.0
@export var reach: float = 1.6

@export_group("Apontar")
@export var ping_seconds: float = 4.0
## Intervalo mínimo entre dois lugares do mesmo jogador.
@export var ping_every: float = 0.5
## À frente do personagem, para quem usa controle.
@export var ping_distance: float = 3.0

@export_group("Escorregar")
## Velocidade ao passar do ângulo de escorregão, mais um tanto por grau acima.
@export var slide_base: float = 1.0
@export var slide_per_degree: float = 0.5
@export var slide_max: float = 8.0

@export_group("Carga")
@export var weights: Dictionary[Kind, float] = {
	Kind.SMALL: 1.0, Kind.MEDIUM: 1.5, Kind.LARGE: 2.0, Kind.STATUE: 2.0
}
@export var gold: Dictionary[Kind, int] = {Kind.SMALL: 100, Kind.MEDIUM: 150, Kind.LARGE: 250}
@export var speeds: Dictionary[Kind, float] = {
	Kind.SMALL: 3.5, Kind.MEDIUM: 3.5, Kind.LARGE: 2.0, Kind.STATUE: 2.0
}
## O que há no templo: x, z e o tipo.
@export var layout: Array[Vector3] = [
	Vector3(0, 6, Kind.LARGE),
	Vector3(5, -3, Kind.SMALL),
	Vector3(-5, -3, Kind.SMALL),
	Vector3(3, 0, Kind.STATUE),
	Vector3(-3, 0, Kind.STATUE),
	Vector3(0, -4, Kind.MEDIUM),
]


func stiffness_for(players: int) -> float:
	return stiffness / maxi(1, players)


func weight_of(kind: Kind) -> float:
	return weights.get(kind, 0.0)


func gold_of(kind: Kind) -> int:
	return gold.get(kind, 0)


func speed_with(kind: Kind) -> float:
	return speeds.get(kind, walk_speed)


func limit_at(elapsed: float) -> float:
	return maxf(limit_min, limit_start - elapsed / limit_drop_every)


func slip_at(elapsed: float) -> float:
	return limit_at(elapsed) - slip_margin


## Rachaduras do pino: quatro estágios iguais entre o limite inicial e o mínimo.
func pin_stage_at(elapsed: float) -> int:
	var span: float = maxf(0.001, limit_start - limit_min)
	return clampi(floori((limit_start - limit_at(elapsed)) / span * 4.0), 0, 3)


## Deslocamento por segundo de quem escorrega, na direção do lado baixo.
func slide_velocity(tilt: Vector2, slip: float) -> Vector2:
	var over: float = tilt.length() - slip
	if over <= 0.0:
		return Vector2.ZERO
	return tilt.normalized() * minf(slide_max, slide_base + slide_per_degree * over)
