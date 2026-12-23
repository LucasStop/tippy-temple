class_name PixelView
extends SubViewportContainer

## Imagem de 360 linhas ampliada por número inteiro, com câmera que gira em
## passos. A câmera mira o centro do disco, então ele nunca sai do lugar.

const LINES: int = 360
const HEIGHT_IN_METERS: float = 21.0
const FIRST_YAW: float = 20.0
const YAW_STEP: float = 45.0
const PITCH: float = -35.0

var world: SubViewport = SubViewport.new()
var turns: int = 0

var _camera: Camera3D = Camera3D.new()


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


func _process(_delta: float) -> void:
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
