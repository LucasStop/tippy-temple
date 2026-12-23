extends RefCounted

## Procura teleporte visível (US-06): salto acima de `TOLERANCE` além do que a
## velocidade permite, em coordenadas do disco. Chame `sample` uma vez por
## quadro, depois da interpolação.
##
## A interpolação espalha o salto de um passo de rede por vários quadros, então a
## conta é feita numa janela de `WINDOW`, não de um quadro ao outro. Limite: com
## escorregão acima de uns 5 m/s, um salto de 1 m ainda passa.

const TOLERANCE: float = 0.5
## Cabe um passo de rede inteiro (33 ms).
const WINDOW: float = 0.05
## Ao pegar uma relíquia ela salta para quem carrega, de propósito.
const HOLDER_GRACE: float = 0.25

## Maior excesso visto, em metros.
var worst: float = 0.0
var jumps: Array[String] = []

var _seen: Dictionary[String, Dictionary] = {}


func sample(arena: Arena, delta: float) -> void:
	var slide: Vector2 = arena.balance.slide_velocity(arena.tilt, arena.slip())
	var speed: float = arena.balance.walk_speed + slide.length()
	for player: Player in arena.players:
		track(String(player.name), player.pos, 0, delta, speed)
	for item: Item in arena.items:
		if item.state in [Cargo.State.LOOSE, Cargo.State.HELD]:
			track(String(item.name), item.pos, item.holder, delta, speed)
		else:
			_seen.erase(String(item.name))


## `speed` é o máximo que o objeto anda por segundo neste quadro.
func track(key: String, pos: Vector3, holder: int, delta: float, speed: float) -> void:
	# A queda é vertical e a volta à ponte não conta: recomeça quando voltar.
	if pos.y < 0.0:
		_seen.erase(key)
		return
	var last: Dictionary = _seen.get(key, {})
	var grace: float = maxf(0.0, last.get("grace", 0.0) - delta)
	if last.get("holder", holder) != holder:
		grace = HOLDER_GRACE
	# Cada ponto: posição, idade e quanto dava para andar desde então.
	var trail: Array = last.get("trail", []) if grace == 0.0 else []
	var at: Vector2 = Vector2(pos.x, pos.z)
	var excess: float = -INF
	for point: Array in trail:
		point[1] += delta
		point[2] += speed * delta
		excess = maxf(excess, at.distance_to(point[0]) - point[2])
	worst = maxf(worst, excess)
	if excess > TOLERANCE:
		jumps.append("%s %.2f m além, em %s" % [key, excess, pos])
		trail.clear()
	trail = trail.filter(func(point: Array) -> bool: return point[1] < WINDOW - 0.001)
	trail.append([at, 0.0, 0.0])
	_seen[key] = {"holder": holder, "grace": grace, "trail": trail}
