class_name ProgressKeeper
extends Node

## Grava o ouro deste jogador uma vez por rodada. Filho de `Main`, que o cria antes
## de qualquer tela: ouve os sinais primeiro, com o templo ainda de pé.

## Jogou a rodada atual e ainda não gravou.
var _pending: bool = false
## Guardado no começo: sem rede, todos parecem anfitrião.
var _host: bool = false

@onready var _main: Main = get_parent() as Main


func _ready() -> void:
	_main.round_started.connect(_on_round_started)
	_main.round_ended.connect(_on_round_ended)
	_main.ended.connect(_on_ended)
	_main.leaving.connect(_on_leaving)


## O anfitrião que fecha o jogo também encerra a partida.
func _exit_tree() -> void:
	_on_leaving()


func _on_round_started(_round: int) -> void:
	_pending = _main.arena.player_with(multiplayer.get_unique_id()) != null
	_host = multiplayer.is_server()


func _on_round_ended(_result: MatchRules.Result, gold: int) -> void:
	if _pending:
		_pending = false
		ProgressFile.add(gold)


func _on_ended(reason: Session.Reason) -> void:
	_abandon(_host or reason == Session.Reason.HOST_LEFT)


func _on_leaving() -> void:
	_abandon(_host)


## A rodada acabou sem anúncio. Sem resultado, só conta (como derrota) quando foi o
## anfitrião que saiu.
func _abandon(host_left: bool) -> void:
	if not _pending or _main.arena == null:
		return
	_pending = false
	var result: MatchRules.Result = _main.arena.result
	if result == MatchRules.Result.NONE:
		if not host_left:
			return
		result = MatchRules.Result.DEFEAT
	ProgressFile.add(MatchRules.payout_of(result, _main.arena.gold))
