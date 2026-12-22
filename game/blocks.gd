class_name Blocks
extends RefCounted

## Blocos cinza do protótipo. A arte entra na fatia vertical.

const TOON: Shader = preload("res://game/shaders/toon.gdshader")


static func add(
	parent: Node3D, size: Vector3, at: Vector3, color: Color, person: bool = false
) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	return add_mesh(parent, box, at, color, person)


static func add_mesh(
	parent: Node3D, mesh: Mesh, at: Vector3, color: Color, person: bool = false
) -> MeshInstance3D:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = TOON
	paint.set_shader_parameter("color", color)
	paint.set_shader_parameter("ambient_energy", 0.95 if person else 0.55)
	var block: MeshInstance3D = MeshInstance3D.new()
	block.mesh = mesh
	block.material_override = paint
	block.position = at
	parent.add_child(block)
	return block
