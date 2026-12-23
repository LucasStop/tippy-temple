extends GdUnitTestSuite

## A arte segue o estado replicado, sem `Arena.step`: é o que o convidado vê.

const DT: float = 1.0 / 30.0
const LARGE: int = 0
const RIGHT_SMALL: int = 1
const STATUE: int = 3

var _arena: Arena
var _player: Player
var _calm: bool


func before_test() -> void:
	_calm = Options.current.reduce_motion
	Options.current.reduce_motion = false
	_arena = auto_free(Arena.new([1, 2, 3, 4, 5]))
	add_child(_arena)
	_player = _arena.players[0]
	_player.pos = Vector3(2, 0, 2)
	_see()
	# A chegada ao ponto de partida não conta como andar.
	_stand()


func after_test() -> void:
	Options.current.reduce_motion = _calm


func _see() -> StringName:
	_player.avatar._process(DT)
	return _player.avatar.clip


func _stand() -> StringName:
	for frame: int in 5:
		_see()
	return _see()


func _walk() -> StringName:
	_player.pos.x += 0.1
	return _see()


func _take(item: int) -> void:
	_arena.items[item].holder = _player.id
	_arena.items[item].state = Cargo.State.HELD


func _release(item: int) -> void:
	_arena.items[item].holder = 0
	_arena.items[item].state = Cargo.State.LOOSE


func test_the_look_comes_from_the_join_order() -> void:
	var looks: Array[int] = []
	for player: Player in _arena.players:
		looks.append(player.look)
	assert_array(looks).is_equal([0, 1, 2, 3, 0])


func test_movement_chooses_the_animation() -> void:
	assert_str(_player.avatar.clip).is_equal("idle")
	assert_str(_walk()).is_equal("walk")
	assert_str(_stand()).is_equal("idle")
	_player.crouching = true
	assert_str(_see()).is_equal("crouch")
	_player.crouching = false
	_player.pos.y = 0.8
	assert_str(_see()).is_equal("jump")
	_player.pos.y = -2.0
	assert_str(_see()).is_equal("fall")


func test_a_steep_floor_shows_sliding() -> void:
	_arena.tilt = Vector2(_arena.slip() + 2.0, 0)
	assert_str(_walk()).is_equal("slide")


func test_cargo_chooses_the_animation() -> void:
	_take(LARGE)
	assert_str(_see()).is_equal("pick")
	assert_str(_walk()).is_equal("carry")
	_stand()
	_release(LARGE)
	assert_str(_see()).is_equal("drop")
	_take(STATUE)
	assert_str(_walk()).is_equal("push")


func test_victory_cheers() -> void:
	_arena.result = MatchRules.Result.VICTORY
	assert_str(_see()).is_equal("cheer")


func test_a_held_relic_is_drawn_in_the_hands_and_keeps_its_state() -> void:
	var item: Item = _arena.items[RIGHT_SMALL]
	var rules_at: Vector3 = item.pos
	_take(RIGHT_SMALL)
	item._process(DT)
	assert_float(item.global_position.distance_to(_player.avatar.hold.global_position)).is_less(1.0)
	assert_vector(item.pos).is_equal(rules_at)
	assert_int(item.state).is_equal(Cargo.State.HELD)
	assert_int(item.holder).is_equal(_player.id)


func test_the_pin_shows_the_crack_of_the_moment() -> void:
	var temple: Temple = _arena.get_node("Temple")
	_arena.elapsed = 100000.0
	temple._process(DT)
	assert_int(temple.stage).is_equal(3)


func test_dust_falls_only_while_the_temple_is_in_danger() -> void:
	var temple: Temple = auto_free(Temple.new(_arena))
	add_child(temple)
	var bursts: Callable = func() -> int:
		return temple.get_children().filter(func(node: Node) -> bool: return node is Fx).size()
	var before: int = bursts.call()
	temple._dust(1.0)
	assert_int(bursts.call()).is_equal(before)
	_arena.tilt = Vector2(_arena.slip() + 1.0, 0)
	temple._dust(1.0)
	assert_int(bursts.call()).is_equal(before + 1)
	_arena.result = MatchRules.Result.DEFEAT
	temple._dust(1.0)
	assert_int(bursts.call()).is_equal(before + 1)


func test_nobody_in_the_doorway_touches_a_post() -> void:
	var inner: float = _arena.balance.door_half_width + 0.5
	for post: String in ["batente_n", "batente_s"]:
		var node: MeshInstance3D = _arena.get_node("Temple").find_child(post, true, false)
		var box: AABB = node.global_transform * node.get_aabb()
		assert_float(minf(absf(box.position.z), absf(box.end.z))).is_greater_equal(inner)


func test_reduced_motion_keeps_only_a_small_delivery() -> void:
	var full: Fx = Fx.burst(_arena, Fx.Kind.DELIVER, Vector3.ZERO)
	Options.current.reduce_motion = true
	for kind: Fx.Kind in [
		Fx.Kind.LAND, Fx.Kind.SLIDE, Fx.Kind.SPARKLE, Fx.Kind.CRACK, Fx.Kind.DUST
	]:
		assert_object(Fx.burst(_arena, kind, Vector3.ZERO)).is_null()
	var small: Fx = Fx.burst(_arena, Fx.Kind.DELIVER, Vector3.ZERO)
	assert_int(small.amount).is_less(full.amount)


## O material sobrevive aos grãos, senão o shader é recompilado no meio da partida.
func test_every_burst_of_a_kind_shares_its_material() -> void:
	var first: Fx = Fx.burst(_arena, Fx.Kind.LAND, Vector3.ZERO)
	var second: Fx = Fx.burst(_arena, Fx.Kind.LAND, Vector3.ZERO)
	assert_object((second.mesh as BoxMesh).material).is_same((first.mesh as BoxMesh).material)


## Os comandos de um convidado não chegam aos outros: agachar vai no estado.
func test_crouching_travels_with_the_state() -> void:
	var sync: RollbackSynchronizer = (
		_player.find_children("*", "RollbackSynchronizer", true, false)[0]
	)
	assert_array(sync.state_properties).contains([":crouching"])
	_player.input.crouch = true
	_player.simulate(0.03)
	assert_bool(_player.crouching).is_true()


## Interrompida por um pulo, a animação de pegar não volta no pouso.
func test_a_jump_ends_the_pick_animation() -> void:
	_take(LARGE)
	assert_str(_see()).is_equal(&"pick")
	_player.pos.y = 0.5
	assert_str(_see()).is_equal(&"jump")
	_player.pos.y = 0.0
	assert_str(_stand()).is_equal(&"carry")


## Entre dois passos da rede o pouso pode ser visto só um pouco acima do zero.
func test_landing_is_seen_between_two_steps() -> void:
	_player.pos.y = 0.5
	_see()
	var before: int = _arena.find_children("*", "CPUParticles3D", true, false).size()
	_player.pos.y = 0.005
	_see()
	assert_int(_arena.find_children("*", "CPUParticles3D", true, false).size()).is_greater(before)


func test_coming_back_to_the_bridge_is_not_a_walk() -> void:
	_player.pos += Vector3(4, 0, 0)
	assert_str(_see()).is_equal(&"idle")
