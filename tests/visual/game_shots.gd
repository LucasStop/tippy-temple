extends Node

## Capturas do jogo em janela real, para conferir a arte à mão, e a medida de
## quadros por segundo. Encena o estado direto no templo, sem passo de rede:
##   godot --path . res://tests/visual/game_shots.tscn [-- --only=NOME] [--fps]
## Grava em design/screenshots/jogo/. Não lê nem escreve as opções de quem joga.

const OUT: String = "res://design/screenshots/jogo/"
const LARGE: int = 0
const SMALL: int = 1
const OTHER_SMALL: int = 2
const STATUE: int = 3
const CROWN: int = 5

var _main: Node
var _arena: Arena
var _only: String = ""


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			_only = argument.get_slice("=", 1)
	_run.call_deferred()


func _run() -> void:
	# Caminho que não existe: `main` carrega os padrões e nada é gravado.
	Options.path = "user://capture-options.cfg"
	ProgressFile.path = ""
	DirAccess.make_dir_recursive_absolute(OUT)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _frames(5)
	# Sem o passo de rede, quem manda no estado é este script.
	NetworkTime.stop()
	_main.set_process(false)
	if "--fps" in OS.get_cmdline_user_args():
		await _measure()
	else:
		await _shoot_all()
	get_tree().quit()


## Um templo novo com quatro jogadores, um de cada aparência.
func _fresh() -> void:
	if _main.arena != null:
		_main.arena.free()
	_main.arena = Arena.new([1, 2, 3, 4])
	_arena = _main.arena
	_arena.name = "Arena%d" % Time.get_ticks_usec()
	_main.view.world.add_child(_arena)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _put(player: int, at: Vector3) -> void:
	_arena.players[player].pos = at


func _carry(item: int, player: int) -> void:
	_arena.items[item].grab(_arena.players[player])
	_arena.items[item].pos = _arena.players[player].pos


## Vira o boneco para a câmera.
func _face_camera(player: int) -> void:
	var yaw: float = _main.view.yaw()
	var avatar: Avatar = _arena.players[player].avatar
	avatar.set("_yaw", yaw + PI)


## Anda `direction` por um tempo, mexendo só na posição, como o convidado vê.
func _walk(players: Array[int], direction: Vector2, time: float) -> void:
	var left: float = time
	while left > 0.0:
		await get_tree().process_frame
		var delta: float = get_tree().root.get_process_delta_time()
		left -= delta
		for player: int in players:
			_arena.players[player].pos += Vector3(direction.x, 0, direction.y) * delta


func _save(shot: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(OUT + shot + ".png")
	print("captura ", shot)


func _wanted(shot: String) -> bool:
	return _only == "" or shot.begins_with(_only)


func _shoot_all() -> void:
	var shots: Array[Callable] = [
		_start,
		_carrying,
		_carrying_turned,
		_door,
		_push,
		_tilted,
		_flipping,
		_cracks,
		_fallen,
		_motion,
		_victory,
		_turns,
	]
	for shot: Callable in shots:
		if _wanted(shot.get_method().trim_prefix("_")):
			_main.view.turns = 0
			_main.view._aim()
			_fresh()
			await _frames(3)
			await shot.call()


func _start() -> void:
	await _seconds(0.6)
	await _save("start")


func _carrying() -> void:
	var items: Array[int] = [SMALL, LARGE, CROWN, OTHER_SMALL]
	for player: int in 4:
		_put(player, Vector3(-4.5 + player * 3.0, 0, 3))
		_carry(items[player], player)
		_face_camera(player)
	await _seconds(0.8)
	await _save("carrying")


func _carrying_turned() -> void:
	var items: Array[int] = [SMALL, LARGE, CROWN, OTHER_SMALL]
	for player: int in 4:
		_put(player, Vector3(-4.5 + player * 3.0, 0, 3))
		_carry(items[player], player)
		_arena.players[player].avatar.set(
			"_yaw", _main.view.yaw() + PI + player * PI / 2.0 + PI / 4.0
		)
	await _seconds(0.8)
	await _save("carrying_turned")


func _door() -> void:
	_put(0, Vector3(12, 0, 1.5))
	_put(1, Vector3(12, 0, -1.5))
	_put(2, Vector3(14, 0, 1.5))
	_put(3, Vector3(11, 0, -1.5))
	_carry(LARGE, 2)
	for player: int in 4:
		_face_camera(player)
	await _seconds(0.6)
	await _save("door")
	_arena.tilt = Vector2(16, 6)
	await _seconds(0.4)
	await _save("door_tilted")
	# Passando pelo vão nos dois limites, de lado para os postes.
	_arena.tilt = Vector2.ZERO
	_put(2, Vector3(12, 0, 1.5))
	_put(0, Vector3(14.5, 0, 0))
	for player: int in 4:
		_arena.players[player].avatar.set("_yaw", PI / 2.0 if player % 2 == 0 else -PI / 2.0)
	await _seconds(0.4)
	await _save("door_passing")


func _push() -> void:
	_put(0, Vector3(3, 0, 1.2))
	_put(1, Vector3(-3, 0, 1.2))
	_arena.items[STATUE].grab(_arena.players[0])
	_arena.items[STATUE + 1].grab(_arena.players[1])
	await _frames(3)
	for step: int in 20:
		await get_tree().process_frame
		for player: int in 2:
			_arena.players[player].pos.z -= 0.03
			_arena.items[STATUE + player].pos.z -= 0.03
	await _save("push")


func _tilted() -> void:
	_put(0, Vector3(-6, 0, 3))
	_put(1, Vector3(4, 0, -5))
	_put(2, Vector3(9, 0, 0))
	_put(3, Vector3(-1, 0, -2))
	_carry(LARGE, 0)
	_arena.tilt = Vector2(14, 12)
	await _walk([1, 3], Vector2(0.75, 0.65) * 3.0, 0.7)
	await _save("tilted")


func _flipping() -> void:
	_put(0, Vector3(2, 0, 3))
	_put(1, Vector3(6, 0, -2))
	_put(2, Vector3(-5, 0, 1))
	_put(3, Vector3(0, 0, -6))
	_arena.result = MatchRules.Result.DEFEAT
	_arena.tilt = Vector2(32, 32).limit_length(45.0)
	await _walk([0, 1, 2], Vector2(1, 1), 0.6)
	await _save("flipping")


func _cracks() -> void:
	var balance: Balance = _arena.balance
	for stage: int in [1, 2, 3]:
		_arena.elapsed = stage * 75.0 + 1.0
		assert(Temple.pin_stage(balance.limit_at(_arena.elapsed), balance) == stage)
		await _seconds(0.15)
		await _save("crack_%d" % stage)


func _fallen() -> void:
	_put(0, Vector3(1, 0, 11.5))
	_put(1, Vector3(-9, 0, 2))
	_put(2, Vector3(12, 0, 0))
	await _frames(2)
	_arena.players[0].pos.y = -3.0
	await _seconds(0.3)
	await _save("fallen")


## Pular, pousar, agachar, escorregar, pegar e soltar no mesmo quadro.
func _motion() -> void:
	_put(0, Vector3(-5, 0, 2))
	_put(1, Vector3(-1.5, 0, 3))
	_put(2, Vector3(2, 0, 4))
	_put(3, Vector3(5.5, 0, 2))
	for player: int in 4:
		_face_camera(player)
	await _frames(3)
	_arena.players[0].pos.y = 1.2
	_arena.players[1].crouching = true
	_carry(SMALL, 2)
	await _seconds(0.35)
	await _save("jump_crouch_pick")
	_arena.items[SMALL].let_go()
	_arena.items[SMALL].pos = Vector3(2.8, 0, 4.6)
	_arena.players[0].pos.y = 0.0
	await _seconds(0.12)
	await _save("land_drop")
	_arena.tilt = Vector2(_arena.slip() + 6.0, 0)
	await _walk([0, 3], Vector2(2.0, 0), 0.5)
	await _save("slide")


func _victory() -> void:
	for player: int in 4:
		_put(player, Vector3(11.0 + player * 1.3, 0, 0.9 if player % 2 == 0 else -0.9))
	_arena.items[SMALL].pos = Vector3(10.5, 0, 0)
	await _frames(3)
	_arena.items[SMALL].state = Cargo.State.DELIVERED
	await _seconds(0.15)
	await _save("delivery")
	_arena.result = MatchRules.Result.VICTORY
	await _seconds(0.45)
	await _save("victory")


## Os oito giros da câmera: nenhuma coluna pode cobrir o disco.
func _turns() -> void:
	_arena.tilt = Vector2(10, 0)
	for turn: int in 8:
		_main.view.turns = turn
		_main.view._aim()
		await _frames(4)
		await _save("turn_%d" % turn)
	DisplayServer.window_set_size(Vector2i(1280, 960))
	_main.view.turns = 0
	_main.view._aim()
	await _seconds(0.5)
	await _save("turn_4x3")
	DisplayServer.window_set_size(Vector2i(1920, 1080))


## Tempo de criar o templo e do primeiro quadro, e quadros por segundo sem vsync
## com quatro jogadores, partículas e o chão balançando.
func _measure() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for round_number: int in 2:
		var before: int = Time.get_ticks_usec()
		_fresh()
		var built: int = Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		print(
			(
				"templo %d: criar %.1f ms, primeiro quadro %.1f ms"
				% [
					round_number + 1,
					(built - before) / 1000.0,
					(Time.get_ticks_usec() - built) / 1000.0
				]
			)
		)
		await _seconds(0.5)
	_put(0, Vector3(-4, 0, 2))
	_put(1, Vector3(2, 0, -3))
	_put(2, Vector3(5, 0, 4))
	_put(3, Vector3(-2, 0, -5))
	_carry(LARGE, 0)
	_carry(SMALL, 1)
	await _seconds(1.0)
	var frames: int = 0
	var worst: float = 0.0
	var start: int = Time.get_ticks_usec()
	var last: int = start
	while Time.get_ticks_usec() - start < 5_000_000:
		var phase: float = (Time.get_ticks_usec() - start) / 1_000_000.0
		_arena.tilt = Vector2.from_angle(phase) * 14.0
		_arena.players[2].pos.x = 5.0 + sin(phase * 3.0)
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		frames += 1
	print(
		(
			"janela %s: %.0f quadros por segundo, pior quadro %.1f ms, %d chamadas de desenho"
			% [
				DisplayServer.window_get_size(),
				frames / 5.0,
				worst,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			]
		)
	)
