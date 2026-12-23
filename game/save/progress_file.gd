class_name ProgressFile
extends RefCounted

## Ouro guardado (US-12): JSON com `version` e `gold`, com cópia `.bak`. O arquivo
## é editável pelo jogador, então tudo o que vem dele é conferido antes de usar.

const VERSION: int = 1
## Limites contra arquivo estragado, não de balanceamento.
const MAX_GOLD: int = 1_000_000_000
const MAX_BYTES: int = 1 << 20

## Vazio não lê nem grava. Sem janela não há jogador: assim teste e E2E nunca
## tocam no progresso de verdade. O teste que precisa de arquivo troca o caminho.
static var path: String = "" if DisplayServer.get_name() == "headless" else "user://progress.json"


static func gold() -> int:
	if path == "":
		return 0
	var data: Dictionary = _read(path)
	if data.is_empty():
		data = _read(path + ".bak")
	return data.get("gold", 0)


## Soma ao que está guardado. Falso se não gravou.
static func add(amount: int) -> bool:
	if path == "" or amount <= 0:
		return false
	var main: Dictionary = _read(path)
	# Regravar um formato que este jogo não conhece apagaria o que veio depois.
	if _is_newer(main) or _is_newer(_read(path + ".bak")):
		return false
	var total: int = mini(MAX_GOLD, gold() + mini(amount, MAX_GOLD))
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"version": VERSION, "gold": total}))
	file.close()
	# Disco cheio deixa o arquivo pela metade: só troca o que abre de volta.
	if _read(temporary).is_empty():
		return false
	# Principal estragado não pode substituir a cópia que ainda abre.
	if not main.is_empty() and DirAccess.copy_absolute(path, path + ".bak") != OK:
		return false
	return DirAccess.rename_absolute(temporary, path) == OK


## Leva os dados de qualquer versão antiga à atual, um passo por versão.
static func upgrade(data: Dictionary) -> Dictionary:
	var upgraded: Dictionary = data.duplicate()
	# 0: só `gold`, sem o campo `version`.
	if upgraded.get("version", 0) == 0:
		upgraded["version"] = 1
	return upgraded


## Vazio quando não abre ou o conteúdo não vale. De uma versão mais nova vêm a
## versão e, se der para entender, o ouro; acima de `MAX_BYTES`, só uma versão nova.
static func _read(from: String) -> Dictionary:
	if from == "" or not FileAccess.file_exists(from):
		return {}
	var file: FileAccess = FileAccess.open(from, FileAccess.READ)
	# Grande demais para ler pode ser de uma versão mais nova: não se regrava.
	if file == null or file.get_length() > MAX_BYTES:
		return {} if file == null else {"version": VERSION + 1}
	var json: JSON = JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	var version: Variant = data.get("version", 0)
	if not _is_count(version):
		return {}
	# Um número enorme viraria negativo em `int` e pareceria versão antiga.
	var known: int = int(minf(version, VERSION + 1))
	if known <= VERSION:
		data = upgrade(data)
	var saved: Variant = data.get("gold")
	if _is_count(saved) and saved <= MAX_GOLD:
		return {"version": maxi(known, VERSION), "gold": int(saved)}
	return {"version": known} if known > VERSION else {}


## O JSON da Godot entrega todo número como `float`.
static func _is_count(value: Variant) -> bool:
	if not (value is float or value is int):
		return false
	var number: float = value
	return is_finite(number) and number >= 0.0 and number == floorf(number)


static func _is_newer(data: Dictionary) -> bool:
	return data.get("version", 0) > VERSION
