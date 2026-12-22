class_name Tilt
extends RefCounted

## Inclinação do templo. O vetor aponta para o lado baixo, no plano (x, z), e o
## comprimento dele é o ângulo em graus.


## Cada corpo é (x, z, peso), em metros e unidades de peso.
static func target(bodies: Array[Vector3], players: int, balance: Balance) -> Vector2:
	var pull: Vector2 = Vector2.ZERO
	for body: Vector3 in bodies:
		pull += Vector2(body.x, body.y) * body.z
	return (pull * balance.stiffness_for(players)).limit_length(balance.max_tilt)


static func step(current: Vector2, goal: Vector2, delta: float, balance: Balance) -> Vector2:
	return current.move_toward(goal, balance.tilt_speed * delta)


static func basis_of(tilt: Vector2) -> Basis:
	if tilt.is_zero_approx():
		return Basis.IDENTITY
	var low: Vector3 = Vector3(tilt.x, 0, tilt.y).normalized()
	return Basis(Vector3.UP.cross(low), deg_to_rad(tilt.length()))


## Onde desenhar o que está em `pos` (coordenadas do disco). A ponte não inclina:
## logo depois da porta a posição passa do chão girado para o fixo aos poucos,
## senão quem cruza a borda saltaria na tela.
static func frame(pos: Vector3, tilt: Vector2, balance: Balance) -> Transform3D:
	var turned: Basis = basis_of(tilt)
	var on_disc: Vector3 = turned * Vector3(pos.x, 0, pos.z) + Vector3.UP * pos.y
	var past: float = Vector2(pos.x, pos.z).length() - balance.disc_radius
	if past <= 0.0 or pos.x <= 0.0 or absf(pos.z) > balance.door_half_width:
		return Transform3D(turned, on_disc)
	var fixed: float = minf(1.0, past / balance.ramp_length)
	return Transform3D(turned.slerp(Basis.IDENTITY, fixed), on_disc.lerp(pos, fixed))
