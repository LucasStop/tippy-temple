class_name MatchRules
extends RefCounted

## Fim de partida e ouro, seção 3 do GDD.

enum Result { NONE, VICTORY, ESCAPE, DEFEAT }

var result: Result = Result.NONE
var elapsed: float = 0.0
var delivered_gold: int = 0
var delivered: int = 0

var _balance: Balance
var _entered: Dictionary[int, bool] = {}
var _over_limit_for: float = 0.0
var _together_for: float = 0.0


func _init(balance: Balance) -> void:
	_balance = balance


## `places` traz só quem está conectado.
func step(delta: float, angle: float, places: Dictionary[int, Walker.Place]) -> void:
	if result != Result.NONE:
		return
	elapsed += delta
	_over_limit_for = _over_limit_for + delta if angle > _balance.limit_at(elapsed) else 0.0
	_together_for = _together_for + delta if _all_out(places) else 0.0
	if _over_limit_for >= _balance.flip_after:
		result = Result.DEFEAT
	elif _together_for >= _balance.exit_after:
		result = Result.VICTORY if delivered > 0 else Result.ESCAPE


func deliver(kind: Balance.Kind) -> void:
	if result != Result.NONE:
		return
	delivered += 1
	delivered_gold += _balance.gold_of(kind)


## O anfitrião saiu: vale como derrota.
func abandon() -> void:
	if result == Result.NONE:
		result = Result.DEFEAT


func payout() -> int:
	return payout_of(result, delivered_gold)


static func payout_of(outcome: Result, gold: int) -> int:
	match outcome:
		Result.VICTORY:
			return gold
		Result.DEFEAT:
			return floori(gold / 2.0)
		_:
			return 0


func _all_out(places: Dictionary[int, Walker.Place]) -> bool:
	var everyone_out: bool = not places.is_empty()
	for id: int in places:
		if places[id] == Walker.Place.DISC:
			_entered[id] = true
		if places[id] != Walker.Place.BRIDGE or not _entered.has(id):
			everyone_out = false
	return everyone_out
