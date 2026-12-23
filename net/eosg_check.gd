extends Node
## Avisa quando o EOSG não foi baixado. Sem ele o jogo abre, mas sem sala online.


func _ready() -> void:
	if not Engine.has_singleton("IEOS"):
		push_warning(
			"EOSG ausente: rode addons/epic-online-services-godot/download.sh (ver README)."
		)
