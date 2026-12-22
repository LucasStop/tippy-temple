class_name Main
extends Node

## Protótipo cinza: uma pessoa sozinha no templo. Sem HUD, porque telas dependem
## de protótipo aprovado: o estado da partida aparece no título da janela.

const RESULTS: Dictionary[MatchRules.Result, String] = {
	MatchRules.Result.VICTORY: "Vitória",
	MatchRules.Result.ESCAPE: "Fuga",
	MatchRules.Result.DEFEAT: "O templo virou",
}

var view: PixelView = PixelView.new()
var arena: Arena

var _round: int = 0
var _ended_for: float = 0.0
var _title: String = ""


func _ready() -> void:
	Controls.register()
	add_child(UsbPad.new())
	add_child(view)
	start_round([multiplayer.get_unique_id()], 1)
	NetworkTime.start()


func _exit_tree() -> void:
	NetworkTime.stop()


## O nome muda a cada rodada, para a rede não confundir o templo novo com o velho.
func start_round(ids: Array[int], round_number: int) -> void:
	if arena != null:
		# Não usar queue_free(): o netfox registra por chamada adiada e acusaria nó fora da árvore.
		arena.free()
	_round = round_number
	_ended_for = 0.0
	arena = Arena.new(ids)
	arena.name = "Arena%d" % round_number
	view.world.add_child(arena)


func _process(delta: float) -> void:
	var ids: Array[int] = []
	for player: Player in arena.players:
		player.input.view_yaw = view.yaw()
		ids.append(player.id)
	_show(status())
	if arena.result != MatchRules.Result.NONE:
		_ended_for += delta
		if _ended_for >= arena.balance.restart_after:
			start_round(ids, _round + 1)


func status() -> String:
	if arena.result != MatchRules.Result.NONE:
		return "%s: %d de ouro" % [RESULTS[arena.result], arena.payout()]
	var limit: float = arena.balance.limit_at(arena.elapsed)
	return "Ouro %d | inclinação %d de %d" % [arena.gold, arena.tilt.length(), limit]


func _show(text: String) -> void:
	if text != _title:
		_title = text
		get_window().title = "Templo Torto | " + text
