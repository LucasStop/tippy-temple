extends GdUnitTestSuite

## Os modelos de `assets/models/`: carregam, têm o tamanho combinado e, nos
## exploradores, o mesmo esqueleto e as onze animações.

const CHARACTERS: Array[String] = ["cartografa", "mergulhador", "cozinheira", "carteiro"]
const ANIMATIONS: Array[String] = [
	"idle", "walk", "pick", "carry", "jump", "fall", "crouch", "drop", "push", "slide", "cheer"
]
const LOOPS: Array[String] = ["idle", "walk", "carry", "crouch", "fall", "push", "slide", "cheer"]
const PIVOTS: Array[String] = ["root", "body", "head", "arm_l", "arm_r", "leg_l", "leg_r", "hold"]
## Largura, altura e profundidade em metros.
const SIZES: Dictionary[String, Vector3] = {
	"vaso": Vector3(0.75, 0.94, 0.75),
	"mascara": Vector3(1.0, 1.1, 0.5),
	"coroa": Vector3(0.81, 0.81, 0.81),
	"estatua": Vector3(1.0, 1.9, 1.0),
	"pino_0": Vector3(1.63, 32.0, 1.63),
	"pino_1": Vector3(1.63, 32.0, 1.63),
	"pino_2": Vector3(1.63, 32.0, 1.63),
	"pino_3": Vector3(1.63, 32.0, 1.63),
	"porta": Vector3(0.5, 3.6, 4.6),
	"ponte_tabua": Vector3(0.45, 0.3, 3.6),
	"corrimao": Vector3(2.0, 1.03, 0.25),
	"nivel_bolha": Vector3(2.0, 0.25, 2.0),
	"coluna": Vector3(2.0, 64.0, 2.0),
	"fatia_disco": Vector3(10.0, 2.13, 7.07),
}


func _spawn(model: String) -> Node3D:
	var scene: PackedScene = load("res://assets/models/%s.glb" % model)
	var instance: Node3D = auto_free(scene.instantiate())
	add_child(instance)
	return instance


func _box(model: Node3D) -> AABB:
	var box: AABB = AABB()
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	for index: int in meshes.size():
		var mesh: MeshInstance3D = meshes[index]
		var part: AABB = mesh.global_transform * mesh.get_aabb()
		box = part if index == 0 else box.merge(part)
	return box


func _player_of(model: Node3D) -> AnimationPlayer:
	return model.find_children("*", "AnimationPlayer", true, false)[0]


func test_pieces_have_the_agreed_size_and_sit_on_the_floor() -> void:
	for model: String in SIZES:
		var box: AABB = _box(_spawn(model))
		assert_vector(box.size).override_failure_message(model).is_equal_approx(
			SIZES[model], Vector3.ONE * 0.05
		)
		# A tábua e o disco são o próprio chão: o topo deles fica em y = 0.
		var floor_y: float = (
			box.end.y if model in ["ponte_tabua", "fatia_disco"] else box.position.y
		)
		assert_float(floor_y).override_failure_message(model).is_equal_approx(0.0, 0.01)


func test_explorers_share_skeleton_height_and_animations() -> void:
	for model: String in CHARACTERS:
		var explorer: Node3D = _spawn(model)
		var box: AABB = _box(explorer)
		assert_float(box.position.y).override_failure_message(model).is_equal_approx(0.0, 0.01)
		# 1,75 m de cabeça; o que passa disso é chapéu, capacete ou panela.
		assert_float(box.end.y).override_failure_message(model).is_between(1.75, 2.15)
		for pivot: String in PIVOTS:
			var node: Node = explorer.find_child(pivot, true, false)
			assert_object(node).override_failure_message(model + " " + pivot).is_not_null()
			assert_bool(node is MeshInstance3D).override_failure_message(pivot).is_false()
		var head: Node3D = explorer.find_child("head", true, false)
		assert_float(head.global_position.y).is_equal_approx(1.0, 0.01)
		var animations: AnimationPlayer = _player_of(explorer)
		assert_array(Array(animations.get_animation_list())).contains_exactly_in_any_order(
			ANIMATIONS
		)
		for animation: String in ANIMATIONS:
			var loops: bool = animations.get_animation(animation).loop_mode != Animation.LOOP_NONE
			assert_bool(loops).override_failure_message(model + " " + animation).is_equal(
				animation in LOOPS
			)


## Nome e loop não bastam: uma animação sem faixas passaria. Em instantes de
## todas elas: algum pivô sai do repouso, nada entra no chão e nenhum braço
## entra na cabeça (ou no que vai nela).
func test_animations_move_without_crossing_head_or_floor() -> void:
	for model: String in CHARACTERS:
		var explorer: Node3D = _spawn(model)
		# Frente para -Z: é para lá que as mãos levam o que carregam.
		var hold: Node3D = explorer.find_child("hold", true, false)
		assert_float(hold.global_position.z).override_failure_message(model).is_less(-0.3)
		var animations: AnimationPlayer = _player_of(explorer)
		var pivots: Array[Node3D] = []
		var rest: Array[Transform3D] = []
		for pivot: String in PIVOTS:
			pivots.append(explorer.find_child(pivot, true, false))
			rest.append(pivots[-1].transform)
		for animation: String in ANIMATIONS:
			var moved: bool = false
			var lowest: float = 0.0
			var inside: int = 0
			# Sem faixas, a pose anterior ficaria e pareceria movimento.
			for index: int in pivots.size():
				pivots[index].transform = rest[index]
			animations.play(animation)
			for step: int in 9:
				animations.seek(animations.get_animation(animation).length * step / 8.0, true)
				for index: int in pivots.size():
					moved = moved or not pivots[index].transform.is_equal_approx(rest[index])
				# O giro e a posição de `root` são do jogo.
				var root: int = PIVOTS.find("root")
				assert_bool(pivots[root].transform.is_equal_approx(rest[root])).is_true()
				lowest = minf(lowest, _box(explorer).position.y)
				inside = maxi(inside, _arm_points_inside_head(explorer))
			var message: String = model + " " + animation
			assert_bool(moved).override_failure_message(message).is_true()
			assert_float(lowest).override_failure_message(message + " %f" % lowest).is_greater(
				-0.03
			)
			# O canto do ombro roça no pescoço (até 6 dos 250 pontos); atravessar passa disso.
			assert_int(inside).override_failure_message(message + " %d" % inside).is_less_equal(6)


## Pontos de uma grade dentro de cada braço que caem dentro de alguma peça da cabeça.
func _arm_points_inside_head(explorer: Node3D) -> int:
	var head: Array[Node] = explorer.find_child("head", true, false).find_children(
		"*", "MeshInstance3D", true, false
	)
	var count: int = 0
	for side: String in ["arm_l_mesh", "arm_r_mesh"]:
		var arm: MeshInstance3D = explorer.find_child(side, true, false)
		var box: AABB = arm.get_aabb()
		for i: int in 125:
			var at: Vector3 = (
				Vector3(i % 5, floorf(i / 5.0) - 5.0 * floorf(i / 25.0), floorf(i / 25.0)) / 4.0
			)
			var point: Vector3 = arm.global_transform * (box.position + box.size * at)
			for mesh: MeshInstance3D in head:
				var local: Vector3 = mesh.global_transform.affine_inverse() * point
				# Encostar não conta: 1 cm de folga para dentro.
				if mesh.get_aabb().grow(-0.01).has_point(local):
					count += 1
					break
	return count


## Agachar encurta as pernas; quem volta a parar não pode ficar encurtado.
func test_idle_restores_what_other_animations_moved() -> void:
	for model: String in CHARACTERS:
		var explorer: Node3D = _spawn(model)
		var animations: AnimationPlayer = _player_of(explorer)
		for pivot: String in PIVOTS:
			var node: Node3D = explorer.find_child(pivot, true, false)
			animations.play("idle")
			animations.seek(0.0, true)
			var rest: Transform3D = node.transform
			for animation: String in ANIMATIONS:
				animations.play(animation)
				animations.seek(0.1, true)
				animations.play("idle")
				animations.seek(0.0, true)
				(
					assert_bool(node.transform.is_equal_approx(rest))
					. override_failure_message(model + " " + pivot + " " + animation)
					. is_true()
				)


func test_door_opening_is_three_metres_wide() -> void:
	var door: Node3D = _spawn("porta")
	var north: MeshInstance3D = door.find_child("batente_n", true, false)
	var south: MeshInstance3D = door.find_child("batente_s", true, false)
	var low: AABB = north.global_transform * north.get_aabb()
	var high: AABB = south.global_transform * south.get_aabb()
	assert_float(high.position.z - low.end.z).is_equal_approx(3.0, 0.01)
	# Sapata no mesmo plano do batente pisca (z-fighting).
	for side: String in ["n", "s"]:
		var post: MeshInstance3D = door.find_child("batente_" + side, true, false)
		var shoe: MeshInstance3D = door.find_child("sapata_" + side, true, false)
		var wood_box: AABB = post.global_transform * post.get_aabb()
		var stone_box: AABB = shoe.global_transform * shoe.get_aabb()
		assert_float(stone_box.position.z).is_less(wood_box.position.z - 0.01)
		assert_float(stone_box.end.z).is_greater(wood_box.end.z + 0.01)


func test_the_level_has_a_bubble_of_its_own() -> void:
	var bubble: Node = _spawn("nivel_bolha").find_child("bubble", true, false)
	assert_object(bubble).is_not_null()
	assert_bool(bubble is MeshInstance3D).is_false()
