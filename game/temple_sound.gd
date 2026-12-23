class_name TempleSound
extends Node

## Os sons de uma rodada. Observa o estado que todos os lados têm e nunca o muda:
## o convidado ouve o mesmo que o anfitrião, sem mensagem nova na rede.
##
## Sem posição no espaço: a câmera mostra o templo inteiro, e todos ouvem tudo.

## Som que tem legenda: a chave do texto.
signal captioned(text: StringName)

const DIR: String = "res://assets/audio/sfx/%s.wav"
const STEPS: Array[String] = ["step_1", "step_2", "step_3", "step_4"]
const HEAVY_STEPS: Array[String] = ["step_heavy_1", "step_heavy_2", "step_heavy_3"]
## Metros entre dois passos.
const STRIDE: float = 1.3
## Metros num quadro que só acontecem quando alguém volta para a ponte.
const JUMP_CUT: float = 1.0
## Metros por segundo abaixo dos quais nada raspa no chão.
const MOVING: float = 0.4
## Entre dois passos da rede a posição pode repetir; não é parar.
const STOP_AFTER: float = 0.1
const OTHERS_DB: float = -6.0
## Parte do limite em que a pedra começa a ranger.
const CREAK_FROM: float = 0.2
const CREAK_PITCH: Vector2 = Vector2(0.8, 1.3)
## Quanto o volume de um som contínuo muda por segundo.
const FADE: float = 5.0

var danger: Danger.Level = Danger.Level.SAFE
## Volume de cada som contínuo, de 0 a 1.
var loops: Dictionary[StringName, float] = {&"creak": 0.0, &"drag": 0.0, &"slide": 0.0}
## O último som avulso, para os testes.
var played: Array[String] = []

var _arena: Arena
var _players: Dictionary[StringName, AudioStreamPlayer] = {}
## Guardados: sem dono, cada passo voltaria a ler o arquivo do disco.
var _streams: Dictionary[String, AudioStream] = {}
var _voices: AudioStreamPlayer = AudioStreamPlayer.new()
var _result: MatchRules.Result
var _stage: int
var _was: Dictionary[Node, Vector3] = {}
var _still_for: Dictionary[Node, float] = {}
var _walked: Dictionary[int, float] = {}
var _fallen: Array[int] = []
var _states: Array[Cargo.State] = []


func _init(arena: Arena) -> void:
	_arena = arena
	name = "TempleSound"
	_result = arena.result
	_stage = _pin_stage()
	for item: Item in arena.items:
		_states.append(item.state)


func _ready() -> void:
	for sound: StringName in loops:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = load(DIR % (sound + "_loop"))
		player.bus = &"Sfx"
		add_child(player)
		_players[sound] = player
	_voices.bus = &"Sfx"
	_voices.stream = AudioStreamPolyphonic.new()
	_voices.max_polyphony = 1
	add_child(_voices)
	_voices.play()


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_watch_danger()
	_watch_pin()
	_watch_players(delta)
	_watch_items()
	_watch_end()
	_mix(delta)


## Cada nível avisa ao chegar, só para cima: escorregando e, de novo, virando.
func _watch_danger() -> void:
	var over: bool = _arena.result != MatchRules.Result.NONE
	var now: Danger.Level = Danger.Level.SAFE
	if not over:
		now = Danger.next(danger, _arena.tilt.length(), _arena.elapsed, _arena.balance)
	if now > danger:
		_play("danger", -4.0)
		captioned.emit(&"HUD_C_CREAK")
	danger = now


func _watch_pin() -> void:
	var stage: int = _pin_stage()
	if stage > _stage:
		_play("crack")
		captioned.emit(&"HUD_C_CRACK")
	_stage = stage


func _pin_stage() -> int:
	return _arena.balance.pin_stage_at(_arena.elapsed)


func _watch_players(delta: float) -> void:
	for player: Player in _arena.players:
		var walked: float = _moved(player, player.pos, delta)
		if player.place() == Walker.Place.FALLEN:
			if player.id not in _fallen:
				_fallen.append(player.id)
				_play("fall")
			continue
		_fallen.erase(player.id)
		if player.pos.y > 0.01 or walked > JUMP_CUT or _slides(player):
			continue
		_walked[player.id] = _walked.get(player.id, 0.0) + walked
		if _walked[player.id] < STRIDE:
			continue
		_walked[player.id] = 0.0
		var loaded: bool = _arena.load_of(player.id) != Balance.Kind.NONE
		var steps: Array[String] = HEAVY_STEPS if loaded else STEPS
		var mine: bool = player.id == multiplayer.get_unique_id()
		_play(steps.pick_random(), 0.0 if mine else OTHERS_DB)


## Acima do ângulo de escorregão o chão leva as pessoas: não são passos.
func _slides(player: Player) -> bool:
	var on_floor: bool = player.place() == Walker.Place.DISC and player.pos.y <= 0.01
	return on_floor and _arena.tilt.length() > _arena.slip()


func _watch_items() -> void:
	for index: int in _arena.items.size():
		var item: Item = _arena.items[index]
		var before: Cargo.State = _states[index]
		_states[index] = item.state
		if item.state == before:
			continue
		if item.state == Cargo.State.DELIVERED:
			_play("deliver")
		elif item.state == Cargo.State.LOST:
			# Quem cai com a relíquia já fez o som; a estátua empurrada cai sozinha.
			if before == Cargo.State.LOOSE or item.cargo.is_statue():
				_play("fall", OTHERS_DB)
		elif item.cargo.is_statue():
			continue
		elif item.state == Cargo.State.HELD:
			_play("pick")
		elif before == Cargo.State.HELD:
			_play("drop")


func _watch_end() -> void:
	if _arena.result == _result:
		return
	_result = _arena.result
	if _result == MatchRules.Result.DEFEAT:
		_play("flip")
		captioned.emit(&"HUD_C_FLIP")


func _mix(delta: float) -> void:
	var goal: Dictionary[StringName, float] = {&"creak": 0.0, &"drag": 0.0, &"slide": 0.0}
	var limit: float = _arena.balance.limit_at(_arena.elapsed)
	if _arena.result == MatchRules.Result.NONE:
		var lean: float = clampf(_arena.tilt.length() / limit, 0.0, 1.0)
		goal[&"creak"] = clampf(inverse_lerp(CREAK_FROM, 1.0, lean), 0.0, 1.0)
		_players[&"creak"].pitch_scale = lerpf(CREAK_PITCH.x, CREAK_PITCH.y, lean)
	for item: Item in _arena.items:
		var on_floor: bool = item.state in [Cargo.State.LOOSE, Cargo.State.HELD]
		_moved(item, item.pos, delta)
		if on_floor and _is_moving(item):
			if item.cargo.is_statue():
				goal[&"drag"] = 1.0
			elif item.state == Cargo.State.LOOSE and _arena.tilt.length() > _arena.slip():
				goal[&"slide"] = 1.0
	for player: Player in _arena.players:
		if _slides(player) and _is_moving(player):
			goal[&"slide"] = 1.0
	for sound: StringName in loops:
		loops[sound] = move_toward(loops[sound], goal[sound], FADE * delta)
		var player: AudioStreamPlayer = _players[sound]
		player.volume_linear = loops[sound]
		if loops[sound] > 0.0 and not player.playing:
			player.play()
		elif loops[sound] == 0.0 and player.playing:
			player.stop()


## Metros no chão desde o quadro anterior.
func _moved(who: Node, at: Vector3, delta: float) -> float:
	var step: Vector3 = at - _was.get(who, at)
	_was[who] = at
	var length: float = Vector2(step.x, step.z).length()
	var moving: bool = length > MOVING * delta and length < JUMP_CUT
	_still_for[who] = 0.0 if moving else _still_for.get(who, STOP_AFTER) + delta
	return length


func _is_moving(who: Node) -> bool:
	return _still_for[who] < STOP_AFTER


func _play(sound: String, volume_db: float = 0.0) -> void:
	played.append(sound)
	var voices: AudioStreamPlaybackPolyphonic = _voices.get_stream_playback()
	if voices != null:
		if not _streams.has(sound):
			_streams[sound] = load(DIR % sound)
		voices.play_stream(_streams[sound], 0.0, volume_db, randf_range(0.95, 1.05))
