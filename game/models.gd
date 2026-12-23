class_name Models
extends RefCounted

## Põe um modelo de `assets/models/` em cena com a luz do jogo (`toon.gdshader`).

const TOON: Shader = preload("res://game/shaders/toon.gdshader")
## Quem joga recebe mais luz ambiente, para o rosto não sumir (DESIGN.md 3.2).
const PEOPLE_LIGHT: float = 0.95
const SCENERY_LIGHT: float = 0.55


static func spawn(parent: Node3D, scene: PackedScene, ambient: float = SCENERY_LIGHT) -> Node3D:
	var model: Node3D = scene.instantiate()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var source: BaseMaterial3D = mesh.mesh.surface_get_material(0)
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = TOON
		paint.set_shader_parameter("albedo_texture", source.albedo_texture)
		paint.set_shader_parameter("ambient_energy", ambient)
		mesh.material_override = paint
	parent.add_child(model)
	return model
