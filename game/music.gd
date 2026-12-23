class_name Music
extends Node

## Música do menu e do templo. As duas camadas do templo tocam sempre juntas, e só
## o volume da de perigo muda: assim ela entra no compasso.

const DIR: String = "res://assets/audio/music/%s.ogg"
const SILENT_DB: float = -60.0
const FADE_SECONDS: float = 1.0
## Abaixo dos efeitos: o rangido é o aviso principal.
const LEVEL_DB: float = -6.0

## O que toca: `menu` ou `temple`.
var track: StringName = &""
var danger: bool = false

var _tracks: Dictionary[StringName, AudioStreamPlayer] = {}
var _layers: AudioStreamSynchronized = AudioStreamSynchronized.new()
var _danger_volume: float = 0.0


func _init() -> void:
	name = "Music"
	_layers.stream_count = 2
	_layers.set_sync_stream(0, load(DIR % "temple"))
	_layers.set_sync_stream(1, load(DIR % "temple_danger"))
	_layers.set_sync_stream_volume(1, SILENT_DB)
	_add(&"menu", load(DIR % "menu"))
	_add(&"temple", _layers)


func _add(id: StringName, stream: AudioStream) -> void:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"Music"
	player.volume_linear = 0.0
	add_child(player)
	_tracks[id] = player


## Repetir a faixa que já toca não a recomeça, nem voltar a uma que ainda some.
func play(id: StringName) -> void:
	if track == id:
		return
	track = id
	if not _tracks[id].playing:
		_tracks[id].play()


func danger_volume() -> float:
	return _danger_volume


func _process(delta: float) -> void:
	var step: float = delta / FADE_SECONDS
	for id: StringName in _tracks:
		var player: AudioStreamPlayer = _tracks[id]
		var level: float = db_to_linear(LEVEL_DB)
		var goal: float = level if id == track else 0.0
		player.volume_linear = move_toward(player.volume_linear, goal, step * level)
		if player.playing and id != track and player.volume_linear == 0.0:
			player.stop()
	_danger_volume = move_toward(_danger_volume, 1.0 if danger else 0.0, step)
	_layers.set_sync_stream_volume(1, maxf(SILENT_DB, linear_to_db(_danger_volume)))
