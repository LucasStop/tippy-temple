class_name Arena
extends Node3D

## O templo e quem está nele. Só o anfitrião chama `step`; os outros recebem o
## resultado e suavizam.

var balance: Balance = Balance.new()
var players: Array[Player] = []

## Estado enviado pela rede.
var tilt: Vector2 = Vector2.ZERO
var elapsed: float = 0.0

var _disc: Node3D = Node3D.new()
var _ramp: Array[MeshInstance3D] = []


func _init(ids: Array[int]) -> void:
	_build()
	for order: int in ids.size():
		var player: Player = Player.new(self, ids[order], order)
		players.append(player)
		add_child(player)
	var sync: StateSynchronizer = StateSynchronizer.new()
	sync.root = self
	sync.properties = [":tilt", ":elapsed"]
	add_child(sync)
	var smooth: TickInterpolator = TickInterpolator.new()
	smooth.root = self
	smooth.properties = [":tilt"]
	add_child(smooth)


func _ready() -> void:
	NetworkTime.on_tick.connect(_on_tick)


func _on_tick(delta: float, _tick: int) -> void:
	if is_multiplayer_authority():
		step(delta)


func step(delta: float) -> void:
	elapsed += delta
	var goal: Vector2 = Tilt.target(_bodies(), players.size(), balance)
	tilt = Tilt.step(tilt, goal, delta, balance)


func slip() -> float:
	return balance.slip_at(elapsed)


func frame(at: Vector3) -> Transform3D:
	return Tilt.frame(at, tilt, balance)


func _bodies() -> Array[Vector3]:
	var bodies: Array[Vector3] = []
	for player: Player in players:
		if player.place() == Walker.Place.DISC:
			bodies.append(Vector3(player.pos.x, player.pos.z, balance.player_weight))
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
