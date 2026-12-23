class_name Arena
extends Node3D

## O templo e quem está nele. Só o anfitrião chama `step`; os outros recebem o
## resultado e suavizam.

var balance: Balance = Balance.new()
var players: Array[Player] = []
var items: Array[Item] = []
var rules: MatchRules = MatchRules.new(balance)

## Estado enviado pela rede.
var tilt: Vector2 = Vector2.ZERO
var elapsed: float = 0.0
var result: MatchRules.Result = MatchRules.Result.NONE
var gold: int = 0

## Quem começou a partida, mesmo que já tenha saído.
var _ids: Array[int] = []
## Jogadores no início: a rigidez não muda quando alguém cai da rede.
var _starting_players: int
## Quem saiu e ainda espera o passo para largar a carga.
var _leaving: Array[Player] = []
var _disc: Node3D = Node3D.new()
var _ramp: Array[MeshInstance3D] = []


## `looks` é o personagem de cada um; sem ele, vale a ordem. Sem `ids`, é só o
## cenário, fora da rede.
func _init(ids: Array[int], looks: Array[int] = []) -> void:
	_ids = ids.duplicate()
	_starting_players = ids.size()
	_build()
	for order: int in ids.size():
		var look: int = looks[order] if order < looks.size() else order
		var player: Player = Player.new(self, ids[order], order, look)
		players.append(player)
		add_child(player)
	for spot: Vector3 in balance.layout:
		var item: Item = Item.new(self, int(spot.z) as Balance.Kind, Vector3(spot.x, 0, spot.y))
		item.name = "Item%d" % items.size()
		items.append(item)
		add_child(item)
	if not ids.is_empty():
		_add_netfox()


func _add_netfox() -> void:
	var sync: StateSynchronizer = StateSynchronizer.new()
	sync.root = self
	only_for_players(sync.visibility_filter)
	sync.properties = [":tilt", ":elapsed", ":result", ":gold"]
	var moving: Array[String] = [":tilt"]
	for item: Item in items:
		var path: String = String(item.name)
		sync.properties.append_array([path + ":pos", path + ":state", path + ":holder"])
		moving.append(path + ":pos")
	add_child(sync)
	var smooth: TickInterpolator = TickInterpolator.new()
	smooth.root = self
	smooth.properties = moving
	add_child(smooth)


func _ready() -> void:
	if _ids.is_empty():
		return
	NetworkTime.on_tick.connect(_on_tick)


func _on_tick(delta: float, _tick: int) -> void:
	_dismiss_leaving()
	if is_multiplayer_authority():
		step(delta)


## Quem espera na sala não tem este templo, e a rede não deve mandá-lo a ele.
func only_for_players(filter: PeerVisibilityFilter) -> void:
	filter.add_visibility_filter(_ids.has)


func step(delta: float) -> void:
	for player: Player in players:
		_attend(player)
	for item: Item in items:
		_step_item(item, delta)
	var goal: Vector2 = Tilt.target(_bodies(), _starting_players, balance)
	# Na derrota o disco termina de virar.
	if result == MatchRules.Result.DEFEAT:
		goal = tilt.normalized() * balance.max_tilt
	tilt = Tilt.step(tilt, goal, delta, balance)
	_judge(delta)


## Tira da partida quem caiu da rede; repetir ou errar o id não faz nada. Todos
## os lados chamam, mas só o anfitrião decide o que acontece com a carga.
## Sai de `players` na hora. Com o relógio andando, a carga e o nó esperam o
## próximo passo: entre passos o netfox desenha posições interpoladas e depois
## desfaz o que for escrito.
func remove_player(id: int) -> void:
	var player: Player = player_with(id)
	if player == null or not players.has(player):
		return
	players.erase(player)
	player.hide()
	_leaving.append(player)
	if not NetworkTime.is_initial_sync_done():
		_dismiss_leaving()


func _dismiss_leaving() -> void:
	while not _leaving.is_empty():
		var player: Player = _leaving[0]
		if is_multiplayer_authority():
			# Como num passo comum: quem já caiu não salva a relíquia, quem já
			# cruzou a porta a entrega, e o resto fica no chão.
			if player.place() == Walker.Place.FALLEN:
				_drop_what_fell(player)
			var held: Item = held_by(player.id)
			if held != null:
				_step_item(held, 0.0)
				held.let_go()
		_leaving.erase(player)
		player.free()


## Relíquias que já saíram pela porta.
func delivered() -> int:
	var count: int = 0
	for item: Item in items:
		if item.state == Cargo.State.DELIVERED and not item.cargo.is_statue():
			count += 1
	return count


static func relics_in(of: Balance) -> int:
	var count: int = 0
	for spot: Vector3 in of.layout:
		if int(spot.z) != Balance.Kind.STATUE:
			count += 1
	return count


func payout() -> int:
	return MatchRules.payout_of(result, gold)


func _judge(delta: float) -> void:
	var places: Dictionary[int, Walker.Place] = {}
	for player: Player in players:
		places[player.id] = player.place()
	rules.step(delta, tilt.length(), places)
	elapsed = rules.elapsed
	result = rules.result
	gold = rules.delivered_gold


## Atende os toques de pegar e soltar de um jogador.
func _attend(player: Player) -> void:
	if player.place() == Walker.Place.FALLEN:
		_drop_what_fell(player)
		return
	for pressed: bool in player.acts:
		var held: Item = held_by(player.id)
		if held != null:
			# Segurando, a estátua cai quando a tecla sobe; no resto, cada toque alterna.
			var holding: bool = held.cargo.is_statue() and not player.input.toggle_push
			if pressed != holding:
				held.let_go()
		elif pressed and player.place() == Walker.Place.DISC:
			_grab_nearest(player)
	player.acts.clear()


## Quem cai solta a estátua. A relíquia cai junto e se perde em `_step_item`,
## mesmo que o jogador tente soltá-la no ar.
func _drop_what_fell(player: Player) -> void:
	player.acts.clear()
	var held: Item = held_by(player.id)
	if held != null and held.cargo.is_statue():
		held.let_go()


func _grab_nearest(player: Player) -> void:
	var loose: Array[Cargo] = []
	for item: Item in items:
		loose.append(item.cargo)
	var found: Cargo = Cargo.nearest(loose, player.pos, balance)
	if found != null:
		items[loose.find(found)].grab(player)


func _step_item(item: Item, delta: float) -> void:
	# Acima do ângulo de escorregão ninguém segura uma estátua.
	if item.cargo.is_statue() and tilt.length() > slip():
		item.let_go()
	var carrier: Player = player_with(item.holder)
	if carrier != null:
		item.cargo.follow(carrier.pos, item.grip)
	var before: Cargo.State = item.state
	item.cargo.step(delta, tilt, slip(), balance)
	if item.state == Cargo.State.DELIVERED and before != Cargo.State.DELIVERED:
		rules.deliver(item.cargo.kind)
	if item.state != Cargo.State.HELD:
		item.holder = 0


## Inclui quem está de saída, que ainda carrega até o passo.
func player_with(id: int) -> Player:
	for player: Player in players + _leaving:
		if player.id == id:
			return player
	return null


func held_by(id: int) -> Item:
	for item: Item in items:
		if item.holder == id:
			return item
	return null


func load_of(id: int) -> Balance.Kind:
	var held: Item = held_by(id)
	return held.cargo.kind if held != null else Balance.Kind.NONE


func slip() -> float:
	return balance.slip_at(elapsed)


func frame(at: Vector3) -> Transform3D:
	return Tilt.frame(at, tilt, balance)


func _bodies() -> Array[Vector3]:
	var bodies: Array[Vector3] = []
	for player: Player in players:
		if player.place() == Walker.Place.DISC:
			bodies.append(Vector3(player.pos.x, player.pos.z, balance.player_weight))
	for item: Item in items:
		bodies.append(Vector3(item.pos.x, item.pos.z, item.cargo.weight(balance)))
	return bodies


func _process(_delta: float) -> void:
	_disc.basis = Tilt.basis_of(tilt)
	for index: int in _ramp.size():
		_ramp[index].transform = frame(_plank_at(index)) * Transform3D(Basis(), Vector3.DOWN * 0.15)


func _plank_at(index: int) -> Vector3:
	return Vector3(balance.disc_radius + 0.25 + index * 0.5, 0, 0)


func _build() -> void:
	add_child(_disc)
	for ring: int in 5:
		var outer: float = balance.disc_radius * (5 - ring) / 5.0
		var mesh: CylinderMesh = CylinderMesh.new()
		mesh.top_radius = outer
		mesh.bottom_radius = outer
		mesh.height = 0.6
		mesh.radial_segments = 48
		var color: Color = Color("#E3C185") if ring % 2 == 0 else Color("#D6AE6E")
		Blocks.add_mesh(_disc, mesh, Vector3(0, -0.3 - 0.002 * (4 - ring), 0), color)
	Blocks.add(self, Vector3(1.4, 80, 1.4), Vector3(0, -41, 0), Color("#56626B"))
	var width: float = balance.door_half_width * 2.0 + 0.6
	for index: int in roundi((balance.bridge_end - balance.disc_radius) / 0.5):
		var wood: Color = Color("#8A5A3A") if index % 2 == 0 else Color("#7A4E31")
		var plank: MeshInstance3D = Blocks.add(self, Vector3(0.45, 0.3, width), Vector3.ZERO, wood)
		_ramp.append(plank)
	for side: float in [-1.0, 1.0]:
		var post: Vector3 = Vector3(balance.disc_radius + balance.ramp_length, 1.6, side * 1.9)
		Blocks.add(self, Vector3(0.4, 3.2, 0.4), post, Color("#8A5A3A"))
	var beam: Vector3 = Vector3(balance.disc_radius + balance.ramp_length, 3.4, 0)
	Blocks.add(self, Vector3(0.5, 0.4, 4.6), beam, Color("#C4123F"))
