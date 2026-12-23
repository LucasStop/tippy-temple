class_name ClockGuard
extends RefCounted

## O netfox 1.49.12 aceita de qualquer um a ordem de acertar o relógio, até no
## anfitrião: um convidado modificado congelaria a partida de todos. O `addons/`
## não é editado, então a conferência entra na frente do comando já registrado.
## Ao atualizar o netfox, ver se `_handle_set_timestamp` já confere o remetente.


static func install() -> void:
	var clock: Node = NetworkTimeSynchronizer
	clock._cmd_set_time._handler = func(sender: int, data: PackedByteArray) -> void:
		if accepts_time(clock.multiplayer.is_server(), sender, data):
			clock._handle_set_timestamp(sender, data)
	clock._cmd_pong._handler = func(sender: int, data: PackedByteArray) -> void:
		if accepts_pong(clock.multiplayer.is_server(), sender, data):
			clock._handle_pong(sender, data)


static func accepts_time(server: bool, sender: int, data: PackedByteArray) -> bool:
	return not server and sender == 1 and _is_time(bytes_to_var(data))


static func accepts_pong(server: bool, sender: int, data: PackedByteArray) -> bool:
	if server or sender != 1:
		return false
	var parts: Variant = bytes_to_var(data)
	if not parts is Array or parts.size() != 3 or not parts[0] is int:
		return false
	return _is_time(parts[1]) and _is_time(parts[2])


static func _is_time(value: Variant) -> bool:
	return value is float and is_finite(value) and value >= 0.0
