class_name PixelView
extends SubViewportContainer

## Imagem de 360 linhas ampliada por número inteiro, com câmera que gira em
## passos. A câmera mira o centro do disco, então ele nunca sai do lugar.

const LINES: int = 360
const HEIGHT_IN_METERS: float = 21.0
const FIRST_YAW: float = 20.0
const YAW_STEP: float = 45.0
const PITCH: float = -35.0
const SHAKES_PER_SECOND: float = 16.0

var world: SubViewport = SubViewport.new()
var turns: int = 0

## O templo está virando: a imagem treme, menos com "reduzir movimento".
var shaking: bool = false

var _camera: Camera3D = Camera3D.new()
var _shaken_for: float = 0.0


func _init() -> void:
	stretch = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.own_world_3d = true
	add_child(world)
	_add_sky_and_sun()
	_add_camera()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _process(delta: float) -> void:
	_shake(delta)
	if PlayerInput.blocked:
		return
	var turn: int = 0
	if Input.is_action_just_pressed(&"turn_left"):
		turn -= 1
	if Input.is_action_just_pressed(&"turn_right"):
		turn += 1
	if turn != 0:
		turns = posmod(turns + turn, 8)
		_aim()


static func zoom_for(window: Vector2i) -> int:
	return maxi(1, mini(floori(window.x / 640.0), floori(window.y / float(LINES))))


static func yaw_at(turn: int) -> float:
	return deg_to_rad(FIRST_YAW + YAW_STEP * turn)


func yaw() -> float:
	return yaw_at(turns)


## O ponto do disco ou da ponte sob um pixel da janela; fora deles, a borda.
func floor_at(pixel: Vector2, arena: Arena) -> Vector3:
	var at: Vector2 = pixel / stretch_shrink
	var from: Vector3 = _camera.project_ray_origin(at)
	var along: Vector3 = _camera.project_ray_normal(at)
	var turned: Basis = Tilt.basis_of(arena.tilt)
	var on_disc: Variant = Plane(turned.y, 0.0).intersects_ray(from, along)
	var hit: Vector3 = turned.inverse() * on_disc if on_disc != null else Vector3.ZERO
	if Walker.place_at(Vector3(hit.x, 0, hit.z), arena.balance) != Walker.Place.DISC:
		# A ponte não inclina.
		var flat: Variant = Plane(Vector3.UP, 0.0).intersects_ray(from, along)
		# Um fio abaixo de zero já conta como queda.
		var on_bridge: Vector3 = Vector3(flat.x, 0, flat.z) if flat != null else Vector3.INF
		if Walker.place_at(on_bridge, arena.balance) == Walker.Place.BRIDGE:
			hit = on_bridge
	return Pings.on_floor(hit, arena.balance)


## O pixel da janela onde aparece um ponto do mundo.
func on_screen(at: Vector3) -> Vector2:
	return _camera.unproject_position(at) * stretch_shrink


## Um pixel da imagem para cada lado, em passos: metade disso borraria o contorno.
func _shake(delta: float) -> void:
	_shaken_for = _shaken_for + delta if shaking and not Options.current.reduce_motion else 0.0
	var step: int = int(_shaken_for * SHAKES_PER_SECOND) % 4
	var pixel: float = HEIGHT_IN_METERS / LINES
	_camera.h_offset = [0.0, pixel, 0.0, -pixel][step]
	_camera.v_offset = [0.0, 0.0, pixel, 0.0][step]


## A última coluna e a última linha podem passar da janela: melhor que esticar.
func _fit() -> void:
	var window: Vector2i = get_window().size
	var zoom: int = zoom_for(window)
	stretch_shrink = zoom
	size = (Vector2(window) / zoom).ceil() * zoom
	_camera.size = HEIGHT_IN_METERS * (size.y / zoom) / LINES


func _aim() -> void:
	_camera.basis = Basis.from_euler(Vector3(deg_to_rad(PITCH), yaw(), 0))
	_camera.position = _camera.basis.z * 50.0


func _add_camera() -> void:
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.far = 120.0
	world.add_child(_camera)
	_aim()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(2, 2)
	var ink: ShaderMaterial = ShaderMaterial.new()
	ink.shader = preload("res://game/shaders/outline.gdshader")
	ink.set_shader_parameter("ink", Color("#140F18"))
	ink.render_priority = 100
	var outline: MeshInstance3D = MeshInstance3D.new()
	outline.mesh = quad
	outline.material_override = ink
	outline.extra_cull_margin = 16000.0
	outline.position.z = -2.0
	_camera.add_child(outline)


func _add_sky_and_sun() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("#6CB7D4")
	world.add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFF0D0")
	sun.light_energy = 0.85
	sun.rotation_degrees = Vector3(-48, -18, 0)
	sun.shadow_enabled = true
	sun.shadow_blur = 0.0
	sun.shadow_bias = 0.15
	sun.shadow_normal_bias = 3.0
	sun.directional_shadow_max_distance = 90.0
	world.add_child(sun)
